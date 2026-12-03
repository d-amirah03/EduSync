import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
};

function randomHex(bytes = 16): string {
  const arr = new Uint8Array(bytes);
  crypto.getRandomValues(arr);
  return Array.from(arr, (b) => b.toString(16).padStart(2, "0")).join("");
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    let schoolId: string | null = null;
    if (req.method === "POST") {
      try {
        const body = await req.json();
        schoolId = body?.school_id ?? null;
      } catch {
        // empty body is fine
      }
    }

    const authHeader = req.headers.get("Authorization");
    if (!schoolId && authHeader) {
      const jwt = authHeader.replace(/^Bearer\s+/i, "");
      const { data: authData } = await supabase.auth.getUser(jwt);
      if (authData?.user) {
        const { data: profile } = await supabase
          .from("users")
          .select("school_id")
          .eq("auth_user_id", authData.user.id)
          .maybeSingle();
        schoolId = profile?.school_id ?? null;
      }
    }

    let schoolQuery = supabase
      .from("schools")
      .select("id, name, qr_refresh_seconds");
    schoolQuery = schoolId ? schoolQuery.eq("id", schoolId) : schoolQuery.limit(1);

    const { data: school, error: schoolError } = await schoolQuery.maybeSingle();
    if (schoolError || !school) {
      return new Response(
        JSON.stringify({ error: "School not found" }),
        { status: 404, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const refreshSeconds: number = school.qr_refresh_seconds ?? 3;
    // Active refresh window + 2s network grace window (FR-03)
    const ttlSeconds = refreshSeconds + 2;
    const issuedAt = new Date();
    const expiresAt = new Date(issuedAt.getTime() + ttlSeconds * 1000);
    const token = `EDUSYNC:${school.id}:${randomHex(16)}`;

    // Clean up tokens expired more than 30 seconds ago to keep table tiny
    const cleanupCutoff = new Date(issuedAt.getTime() - 30 * 1000).toISOString();
    await supabase
      .from("qr_tokens")
      .delete()
      .eq("school_id", school.id)
      .lt("expires_at", cleanupCutoff);

    const { error: insertError } = await supabase.from("qr_tokens").insert({
      school_id: school.id,
      token,
      issued_at: issuedAt.toISOString(),
      expires_at: expiresAt.toISOString(),
    });

    if (insertError) {
      throw insertError;
    }

    return new Response(
      JSON.stringify({
        token,
        school_id: school.id,
        school_name: school.name,
        refresh_seconds: refreshSeconds,
        issued_at: issuedAt.toISOString(),
        expires_at: expiresAt.toISOString(),
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: err instanceof Error ? err.message : "Internal server error" }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }
});
