import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(payload: unknown, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function getWeekdayName(dateStr: string): string {
  const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
  const d = new Date(`${dateStr}T00:00:00Z`);
  return days[d.getUTCDay()] ?? "Mon";
}

function formatMytTime(iso: string | null): string | null {
  if (!iso) return null;
  const d = new Date(new Date(iso).getTime() + 8 * 60 * 60 * 1000);
  const hh = String(d.getUTCHours()).padStart(2, "0");
  const mm = String(d.getUTCMinutes()).padStart(2, "0");
  return `${hh}:${mm}`;
}

function extractThreeInsights(rawText: string): string[] | null {
  if (!rawText) return null;
  const cleaned = rawText
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/```$/i, "")
    .trim();

  const candidates = [cleaned];
  const objMatch = cleaned.match(/\{[\s\S]*\}/);
  if (objMatch) candidates.push(objMatch[0]);
  const arrMatch = cleaned.match(/\[[\s\S]*\]/);
  if (arrMatch) candidates.push(arrMatch[0]);

  for (const candidate of candidates) {
    try {
      const parsed = JSON.parse(candidate);
      if (Array.isArray(parsed?.insights) && parsed.insights.length > 0) {
        return parsed.insights.slice(0, 3).map((s: unknown) => String(s).trim()).filter(Boolean);
      }
      if (Array.isArray(parsed) && parsed.length > 0) {
        return parsed.slice(0, 3).map((s: unknown) => String(s).trim()).filter(Boolean);
      }
    } catch {
      // try next candidate
    }
  }

  const lines = cleaned
    .split("\n")
    .map((l) => l.replace(/^[-*•\d.)\s]+/, "").trim())
    .filter((l) => l.length > 15 && !l.startsWith("{") && !l.startsWith("}"));
  if (lines.length >= 1) {
    return lines.slice(0, 3);
  }
  return null;
}

interface ProviderAttempt {
  insights: string[] | null;
  status: string;
}

async function callGeminiModel(
  model: string,
  prompt: string,
  apiKey: string,
): Promise<ProviderAttempt> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 9000);
  try {
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        signal: controller.signal,
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: {
            maxOutputTokens: 1024,
            responseMimeType: "application/json",
          },
        }),
      },
    );
    if (!res.ok) {
      const errBody = await res.text().catch(() => "");
      return { insights: null, status: `${model}:http_${res.status}:${errBody.slice(0, 120)}` };
    }
    const data = await res.json();
    const parts = data?.candidates?.[0]?.content?.parts;
    const text = Array.isArray(parts)
      ? parts.map((p: Record<string, unknown>) => String(p?.text ?? "")).join("\n").trim()
      : "";
    const insights = extractThreeInsights(text);
    return { insights, status: insights ? `${model}:ok` : `${model}:parse_failed` };
  } catch (err) {
    return {
      insights: null,
      status: `${model}:error_${err instanceof Error ? err.name : "unknown"}`,
    };
  } finally {
    clearTimeout(timer);
  }
}

async function callGemini(prompt: string, apiKey: string): Promise<ProviderAttempt> {
  const models = ["gemini-3.8-flash", "gemini-3.5-flash-lite", "gemini-3.6-flash"];
  const statuses: string[] = [];
  for (const model of models) {
    const attempt = await callGeminiModel(model, prompt, apiKey);
    if (attempt.insights) return attempt;
    statuses.push(attempt.status);
  }
  return { insights: null, status: statuses.join(" | ") };
}

async function callOpenRouter(prompt: string, apiKey: string): Promise<ProviderAttempt> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 10000);
  try {
    const res = await fetch("https://openrouter.ai/api/v1/chat/completions", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${apiKey}`,
        "HTTP-Referer": "https://github.com/d-amirah03/EduSync",
        "X-Title": "EduSync Attendance Summary",
      },
      signal: controller.signal,
      body: JSON.stringify({
        model: "openrouter/free",
        max_tokens: 900,
        messages: [
          {
            role: "system",
            content:
              "You are an attendance analyst for a Malaysian school. Respond ONLY with valid JSON: {\"insights\": [\"sentence 1\", \"sentence 2\", \"sentence 3\"]}. Never invent staff names; use only the provided staff codes.",
          },
          { role: "user", content: prompt },
        ],
      }),
    });
    if (!res.ok) {
      const errBody = await res.text().catch(() => "");
      return { insights: null, status: `openrouter/free:http_${res.status}:${errBody.slice(0, 120)}` };
    }
    const data = await res.json();
    const msg = data?.choices?.[0]?.message;
    const text = String(msg?.content ?? msg?.reasoning ?? "").trim();
    const insights = extractThreeInsights(text);
    return { insights, status: insights ? "openrouter/free:ok" : "openrouter/free:parse_failed" };
  } catch (err) {
    return {
      insights: null,
      status: `openrouter/free:error_${err instanceof Error ? err.name : "unknown"}`,
    };
  } finally {
    clearTimeout(timer);
  }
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

    const { data: caller } = await supabase
      .from("users")
      .select("id, school_id, role")
      .eq("auth_user_id", authData.user.id)
      .maybeSingle();

    if (!caller || caller.role !== "admin") {
      return jsonResponse({ error: "Administrator access required" }, 403);
    }

    const body = await req.json();
    const nowMyt = new Date(Date.now() + 8 * 60 * 60 * 1000);
    const defaultMonth = `${nowMyt.getUTCFullYear()}-${String(nowMyt.getUTCMonth() + 1).padStart(2, "0")}`;
    const month: string = typeof body?.month === "string" && /^\d{4}-\d{2}$/.test(body.month)
      ? body.month
      : defaultMonth;
    const forceRefresh: boolean = Boolean(body?.force_refresh);
    const allowedLanguages: Record<string, string> = {
      "English": "English",
      "Bahasa Melayu": "Bahasa Melayu",
      "中文": "Simplified Chinese",
      "தமிழ்": "Tamil",
    };
    const requestedLang = typeof body?.language === "string" && body.language in allowedLanguages
      ? allowedLanguages[body.language]
      : "English";

    if (!forceRefresh) {
      const { data: cached } = await supabase
        .from("ai_summaries")
        .select("month, insights, plain_totals, provider, created_at")
        .eq("school_id", caller.school_id)
        .eq("month", month)
        .maybeSingle();

      if (cached) {
        return jsonResponse({ ...cached, cached: true });
      }
    }

    const [yearNum, monthNum] = month.split("-").map(Number);
    const startDate = `${month}-01`;
    const nextMonthDate = new Date(Date.UTC(yearNum, monthNum, 1));
    const endDate = nextMonthDate.toISOString().slice(0, 10);

    const { data: records, error: recError } = await supabase
      .from("attendance_records")
      .select("user_id, attendance_date, check_in_at, check_out_at, is_late, is_early, users!inner(role)")
      .eq("school_id", caller.school_id)
      .gte("attendance_date", startDate)
      .lt("attendance_date", endDate)
      .order("attendance_date", { ascending: true });

    if (recError) throw recError;

    const { count: leaveCount } = await supabase
      .from("leave_overrides")
      .select("id", { count: "exact", head: true })
      .eq("school_id", caller.school_id)
      .gte("leave_date", startDate)
      .lt("leave_date", endDate);

    if (!records || records.length === 0) {
      return jsonResponse({
        month,
        insights: [],
        plain_totals: {
          total_records: 0,
          on_time: 0,
          late: 0,
          early_departures: 0,
          leave_overrides: leaveCount ?? 0,
          weekday_breakdown: {},
        },
        provider: "fallback",
        message: "Insufficient monthly attendance data for this period.",
      });
    }

    const codeMap = new Map<string, string>();
    let tchCounter = 0;
    let akpCounter = 0;

    let onTimeCount = 0;
    let lateCount = 0;
    let earlyCount = 0;
    const weekdayBreakdown: Record<string, { present: number; late: number; early: number }> = {
      Mon: { present: 0, late: 0, early: 0 },
      Tue: { present: 0, late: 0, early: 0 },
      Wed: { present: 0, late: 0, early: 0 },
      Thu: { present: 0, late: 0, early: 0 },
      Fri: { present: 0, late: 0, early: 0 },
    };

    const pseudonymisedRecords = records.map((r: Record<string, unknown>) => {
      const uid = String(r.user_id);
      const roleObj = r.users as { role?: string } | null;
      const role = roleObj?.role === "akp" ? "akp" : "teacher";

      if (!codeMap.has(uid)) {
        if (role === "akp") {
          akpCounter += 1;
          codeMap.set(uid, `AKP-${String(akpCounter).padStart(2, "0")}`);
        } else {
          tchCounter += 1;
          codeMap.set(uid, `TCH-${String(tchCounter).padStart(2, "0")}`);
        }
      }

      const isLate = Boolean(r.is_late);
      const isEarly = Boolean(r.is_early);
      if (isLate) lateCount += 1;
      else onTimeCount += 1;
      if (isEarly) earlyCount += 1;

      const dateStr = String(r.attendance_date);
      const wd = getWeekdayName(dateStr);
      if (!weekdayBreakdown[wd]) {
        weekdayBreakdown[wd] = { present: 0, late: 0, early: 0 };
      }
      weekdayBreakdown[wd].present += 1;
      if (isLate) weekdayBreakdown[wd].late += 1;
      if (isEarly) weekdayBreakdown[wd].early += 1;

      return {
        staff_code: codeMap.get(uid),
        role,
        date: dateStr,
        weekday: wd,
        check_in: formatMytTime(r.check_in_at as string | null),
        check_out: formatMytTime(r.check_out_at as string | null),
        is_late: isLate,
        is_early: isEarly,
      };
    });

    const plainTotals = {
      total_records: records.length,
      on_time: onTimeCount,
      late: lateCount,
      early_departures: earlyCount,
      leave_overrides: leaveCount ?? 0,
      weekday_breakdown: weekdayBreakdown,
    };

    const prompt = [
      `Analyze this pseudonymized school attendance data for month ${month}.`,
      `Return ONLY valid JSON: {"insights": ["insight 1", "insight 2", "insight 3"]}.`,
      `Write all 3 insights in ${requestedLang}. Keep staff codes (e.g. TCH-01, AKP-01) unchanged.`,
      `Each insight must be 1 concise sentence for a school administrator highlighting recurring late arrivals, early departures, or weekday trends. Use only staff codes (e.g. TCH-01, AKP-01). Do not recommend disciplinary action.`,
      `Summary totals: ${JSON.stringify(plainTotals)}`,
      `Coded records: ${JSON.stringify(pseudonymisedRecords.slice(0, 200))}`,
    ].join("\n");

    const geminiKey = Deno.env.get("GEMINI_API_KEY")?.trim();
    const openRouterKey = Deno.env.get("OPENROUTER_API_KEY")?.trim();

    let insights: string[] | null = null;
    let provider: "gemini" | "openrouter" | "fallback" = "fallback";
    const diagnostics: Record<string, string> = {};

    if (geminiKey) {
      const attempt = await callGemini(prompt, geminiKey);
      diagnostics.gemini = attempt.status;
      if (attempt.insights) {
        insights = attempt.insights;
        provider = "gemini";
      }
    } else {
      diagnostics.gemini = "missing_secret";
    }

    if (!insights) {
      if (openRouterKey) {
        const attempt = await callOpenRouter(prompt, openRouterKey);
        diagnostics.openrouter = attempt.status;
        if (attempt.insights) {
          insights = attempt.insights;
          provider = "openrouter";
        }
      } else {
        diagnostics.openrouter = "missing_secret";
      }
    }

    const finalInsights = insights ?? [];

    await supabase.from("ai_summaries").upsert(
      {
        school_id: caller.school_id,
        month,
        insights: finalInsights,
        plain_totals: plainTotals,
        provider,
        created_at: new Date().toISOString(),
      },
      { onConflict: "school_id,month" },
    );

    return jsonResponse({
      month,
      insights: finalInsights,
      plain_totals: plainTotals,
      provider,
      cached: false,
      ...(provider === "fallback" ? { diagnostics } : {}),
    });
  } catch (err) {
    return jsonResponse(
      { error: err instanceof Error ? err.message : "Internal server error" },
      500,
    );
  }
});
