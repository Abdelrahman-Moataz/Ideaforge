// Supabase Edge Function: idea-coach
// Configure GEMINI_API_KEY, GROQ_API_KEY and/or OPENROUTER_API_KEY in Supabase Function secrets.
// Never place provider keys in Flutter, Android, or source control.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return Response.json({ error: "Method not allowed." }, { status: 405, headers: corsHeaders });

  try {
    const body = await req.json();
    const prompt = typeof body.prompt === "string" ? body.prompt.trim() : "";
    const ideaContext = typeof body.ideaContext === "string" ? body.ideaContext.trim() : "";
    if (!prompt || prompt.length > 4000) {
      return Response.json({ error: "Enter a prompt of 1–4000 characters." }, { status: 400, headers: corsHeaders });
    }

    const systemPrompt = "You are IdeaForge's practical startup idea coach. Be clear, constructive, specific, and realistic. Separate assumptions from known facts. Do not claim to verify current market size, competitors, or demand without reliable evidence. Never guarantee success. Prefer concise headings and numbered actions. When relevant, cover customer, problem, alternatives, MVP, validation experiments, risks, and monetization. Help the user test assumptions rather than simply praise the idea.";
    const userPrompt = ideaContext ? "Idea context:\n" + ideaContext + "\n\nUser request:\n" + prompt : prompt;

    // Providers are tried in order. A provider is skipped when its key secret is not set.
    // Secrets (Supabase > Edge Functions > Secrets): GEMINI_API_KEY, GROQ_API_KEY, OPENROUTER_API_KEY.
    // Optional: GEMINI_MODEL, GROQ_MODEL, OPENROUTER_MODEL.
    const providers = [
      {
        name: "gemini",
        key: Deno.env.get("GEMINI_API_KEY"),
        url: "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
        model: Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite",
        headers: {} as Record<string, string>,
      },
      {
        name: "groq",
        key: Deno.env.get("GROQ_API_KEY"),
        url: "https://api.groq.com/openai/v1/chat/completions",
        model: Deno.env.get("GROQ_MODEL") ?? "openai/gpt-oss-120b",
        headers: {} as Record<string, string>,
      },
      {
        name: "openrouter",
        key: Deno.env.get("OPENROUTER_API_KEY"),
        url: "https://openrouter.ai/api/v1/chat/completions",
        model: Deno.env.get("OPENROUTER_MODEL") ?? "nvidia/nemotron-3.5-super-vl:free",
        headers: { "HTTP-Referer": "https://ideaforge.app", "X-Title": "SeedRoad" } as Record<string, string>,
      },
    ].filter((p) => p.key);

    if (providers.length === 0) {
      return Response.json({ error: "AI service is not configured." }, { status: 500, headers: corsHeaders });
    }

    for (const p of providers) {
      try {
        const upstream = await fetch(p.url, {
          method: "POST",
          headers: { "Authorization": `Bearer ${p.key}`, "Content-Type": "application/json", ...p.headers },
          body: JSON.stringify({
            model: p.model,
            messages: [
              { role: "system", content: systemPrompt },
              { role: "user", content: userPrompt },
            ],
            temperature: 0.6,
            max_tokens: 3000,
          }),
          signal: AbortSignal.timeout(50000),
        });
        const data = await upstream.json();
        if (!upstream.ok) {
          console.error(p.name, "request failed:", upstream.status, JSON.stringify(data).slice(0, 600));
          continue;
        }
        const answer = data?.choices?.[0]?.message?.content;
        const text = typeof answer === "string"
          ? answer.trim()
          : Array.isArray(answer)
            ? answer.map((part: { text?: string }) => part.text ?? "").join("\n").trim()
            : "";
        if (text) return Response.json({ text, provider: p.name }, { headers: corsHeaders });
        console.error(p.name, "returned no text");
      } catch (e) {
        console.error(p.name, "error:", e);
      }
    }
    return Response.json({ error: "The AI is busy right now. Please try again in a moment." }, { status: 502, headers: corsHeaders });
  } catch (error) {
    console.error("idea-coach error:", error);
    return Response.json({ error: "Unable to process the AI request." }, { status: 500, headers: corsHeaders });
  }
});
