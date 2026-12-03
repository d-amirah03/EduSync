import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

/** Haversine distance in metres between two GPS coordinates (FR-04). */
function haversineMetres(
  lat1: number,
  lon1: number,
  lat2: number,
  lon2: number,
): number {
  const R = 6371000;
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

/** Returns { dateStr: 'YYYY-MM-DD', minutesFromMidnight: number } in Asia/Kuching (UTC+8). */
function getMalaysiaDateTime(date: Date): { dateStr: string; minutesFromMidnight: number } {
  const mytMs = date.getTime() + 8 * 60 * 60 * 1000;
  const myt = new Date(mytMs);
  const yyyy = myt.getUTCFullYear();
  const mm = String(myt.getUTCMonth() + 1).padStart(2, "0");
  const dd = String(myt.getUTCDate()).padStart(2, "0");
  const minutesFromMidnight = myt.getUTCHours() * 60 + myt.getUTCMinutes();
  return { dateStr: `${yyyy}-${mm}-${dd}`, minutesFromMidnight };
}

function jsonResponse(payload: unknown, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonResponse({ error: "Missing Authorization header" }, 401);
    }
    const jwt = authHeader.replace(/^Bearer\s+/i, "");
    const { data: authData, error: authError } = await supabase.auth.getUser(jwt);
    if (authError || !authData?.user) {
      return jsonResponse({ error: "Invalid or expired session" }, 401);
    }

    const { data: staff, error: staffError } = await supabase
      .from("users")
      .select("id, school_id, full_name, role")
      .eq("auth_user_id", authData.user.id)
      .maybeSingle();

    if (staffError || !staff) {
      return jsonResponse({ error: "Staff profile not linked to this account" }, 403);
    }

    const body = await req.json();
    const token: string | undefined = body?.token;
    const action: "check_in" | "check_out" | undefined = body?.action;
    const latitude: number | undefined = body?.latitude;
    const longitude: number | undefined = body?.longitude;
    const isOfflineSync: boolean = Boolean(body?.is_offline_sync);
    const scannedAtRaw: string | undefined = body?.scanned_at;

    if (!token || (action !== "check_in" && action !== "check_out")) {
      return jsonResponse({ error: "Invalid token or action (must be check_in or check_out)" }, 400);
    }
    if (typeof latitude !== "number" || typeof longitude !== "number") {
      return jsonResponse({ error: "GPS latitude and longitude are required" }, 400);
    }

    const now = new Date();
    if (!isOfflineSync) {
      const { data: qrRow } = await supabase
        .from("qr_tokens")
        .select("id, expires_at")
        .eq("school_id", staff.school_id)
        .eq("token", token)
        .maybeSingle();

      if (!qrRow || new Date(qrRow.expires_at).getTime() < now.getTime()) {
        return jsonResponse(
          { outcome: "expired", error: "Expired or invalid QR code. Please scan again." },
          400,
        );
      }
    } else if (!token.startsWith(`EDUSYNC:${staff.school_id}:`)) {
      return jsonResponse(
        { outcome: "expired", error: "Invalid offline QR token for this school." },
        400,
      );
    }

    const { data: school, error: schoolError } = await supabase
      .from("schools")
      .select("id, name, latitude, longitude, radius_metres")
      .eq("id", staff.school_id)
      .single();

    if (schoolError || !school) {
      return jsonResponse({ error: "School geofence configuration missing" }, 500);
    }

    const distanceMetres = Number(
      haversineMetres(latitude, longitude, school.latitude, school.longitude).toFixed(1),
    );

    if (distanceMetres > school.radius_metres) {
      return jsonResponse(
        {
          outcome: "far",
          distance_metres: distanceMetres,
          radius_metres: school.radius_metres,
          error: `Outside ${school.radius_metres}m school geofence (${distanceMetres}m away).`,
        },
        400,
      );
    }

    const effectiveTime =
      isOfflineSync && scannedAtRaw && !Number.isNaN(Date.parse(scannedAtRaw))
        ? new Date(scannedAtRaw)
        : now;
    const { dateStr, minutesFromMidnight } = getMalaysiaDateTime(effectiveTime);

    const { data: existing } = await supabase
      .from("attendance_records")
      .select("id, check_in_at, check_out_at, is_late, is_early")
      .eq("user_id", staff.id)
      .eq("attendance_date", dateStr)
      .maybeSingle();

    if (action === "check_in" && existing?.check_in_at) {
      return jsonResponse(
        { outcome: "already_recorded", error: "Check-in already recorded for today." },
        409,
      );
    }
    if (action === "check_out" && existing?.check_out_at) {
      return jsonResponse(
        { outcome: "already_recorded", error: "Check-out already recorded for today." },
        409,
      );
    }

    const { data: leaveOverride } = await supabase
      .from("leave_overrides")
      .select("id, reason")
      .eq("user_id", staff.id)
      .eq("leave_date", dateStr)
      .maybeSingle();
    const hasLeaveOverride = Boolean(leaveOverride);

    const ruleRole = staff.role === "akp" ? "akp" : "teacher";
    const { data: rule } = await supabase
      .from("attendance_rules")
      .select("late_after_min, grace_period_min, early_before_min")
      .eq("school_id", staff.school_id)
      .eq("role", ruleRole)
      .maybeSingle();

    const lateAfterMin = rule?.late_after_min ?? (ruleRole === "akp" ? 450 : 410);
    const graceMin = rule?.grace_period_min ?? 5;
    const earlyBeforeMin = rule?.early_before_min ?? (ruleRole === "akp" ? 990 : 770);

    let isLate = existing?.is_late ?? false;
    let isEarly = existing?.is_early ?? false;
    let outcome: "ok" | "late" | "early" = "ok";

    if (action === "check_in") {
      isLate = !hasLeaveOverride && minutesFromMidnight > lateAfterMin + graceMin;
      outcome = isLate ? "late" : "ok";
    } else {
      isEarly = !hasLeaveOverride && minutesFromMidnight < earlyBeforeMin;
      outcome = isEarly ? "early" : "ok";
    }

    const upsertPayload = {
      school_id: staff.school_id,
      user_id: staff.id,
      attendance_date: dateStr,
      check_in_at: action === "check_in" ? effectiveTime.toISOString() : (existing?.check_in_at ?? null),
      check_out_at: action === "check_out" ? effectiveTime.toISOString() : (existing?.check_out_at ?? null),
      is_late: isLate,
      is_early: isEarly,
      pending_sync: false,
      location_verified: true,
      distance_metres: distanceMetres,
      updated_at: now.toISOString(),
    };

    const { data: savedRecord, error: saveError } = await supabase
      .from("attendance_records")
      .upsert(upsertPayload, { onConflict: "user_id,attendance_date" })
      .select()
      .single();

    if (saveError) {
      throw saveError;
    }

    return jsonResponse({
      outcome,
      record: savedRecord,
      distance_metres: distanceMetres,
      server_timestamp: effectiveTime.toISOString(),
      has_leave_override: hasLeaveOverride,
    });
  } catch (err) {
    return jsonResponse(
      { error: err instanceof Error ? err.message : "Internal server error" },
      500,
    );
  }
});
