// Cloudflare Worker proxy for the Gemini API.
// Set GEMINI_API_KEY as a Worker secret. GEMINI_MODEL is optional.
export default {
  async fetch(request, env) {
    const cors = {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type"
    };
    if (request.method === "OPTIONS") return new Response(null, { headers: cors });
    if (request.method !== "POST") return new Response("Method not allowed", { status: 405, headers: cors });

    const apiKey = env.GEMINI_API_KEY;
    const model = env.GEMINI_MODEL || "gemini-3.8-flash";
    if (!apiKey) {
      return Response.json(
        { error: "Gemini is not configured. Add GEMINI_API_KEY as a Cloudflare Worker secret." },
        { status: 503, headers: cors }
      );
    }

    try {
      const body = await request.json();
      const message = body?.message;
      if (typeof message !== "string" || !message.trim() || message.length > 4000) {
        return Response.json({ error: "Invalid message" }, { status: 400, headers: cors });
      }

      const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
      const upstream = await fetch(endpoint, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": apiKey
        },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{
              text: "You are Selenium, a concise bilingual Hindi/English phone assistant. Help plan tasks clearly. You cannot see or control the user's phone and must never claim an action was performed. Never ask for or expose passwords, one-time codes, or private credentials. For messages, comments, purchases, payments, deletions, or other consequential actions, tell the user to review and explicitly confirm before the final action."
            }]
          },
          contents: [{ role: "user", parts: [{ text: message }] }],
          generationConfig: { temperature: 0.3, maxOutputTokens: 700 }
        })
      });

      const data = await upstream.json();
      if (!upstream.ok) {
        return Response.json(
          { error: data?.error?.message || "Gemini request failed" },
          { status: 502, headers: cors }
        );
      }
      const reply = data?.candidates?.[0]?.content?.parts
        ?.map(part => part.text || "")
        .join("")
        .trim();
      return Response.json({ reply: reply || "Gemini returned no text." }, { headers: cors });
    } catch (_) {
      return Response.json({ error: "Invalid request or Gemini connection error" }, { status: 400, headers: cors });
    }
  }
};
