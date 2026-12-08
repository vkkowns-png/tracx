// Cloudflare Worker AI proxy. Configure AI_BASE_URL, AI_API_KEY and AI_MODEL.
export default {
 async fetch(request, env) {
  const cors = {"Access-Control-Allow-Origin":"*","Access-Control-Allow-Methods":"POST, OPTIONS","Access-Control-Allow-Headers":"Content-Type"};
  if (request.method === "OPTIONS") return new Response(null, {headers:cors});
  if (request.method !== "POST") return new Response("Method not allowed", {status:405,headers:cors});
  if (!env.AI_BASE_URL || !env.AI_API_KEY || !env.AI_MODEL) return Response.json({error:"AI backend is not configured"},{status:503,headers:cors});
  try {
   const body = await request.json(), message = body.message;
   if (typeof message !== "string" || !message.trim() || message.length > 4000) return Response.json({error:"Invalid message"},{status:400,headers:cors});
   const upstream = await fetch(env.AI_BASE_URL,{method:"POST",headers:{"Authorization":"Bearer "+env.AI_API_KEY,"Content-Type":"application/json"},body:JSON.stringify({model:env.AI_MODEL,messages:[{role:"system",content:"You are Selenium, a concise bilingual Hindi/English phone assistant. Never claim to have performed device actions. Require confirmation for consequential actions."},{role:"user",content:message}]})});
   const data = await upstream.json();
   if (!upstream.ok) return Response.json({error:"AI provider request failed"},{status:502,headers:cors});
   return Response.json({reply:data.choices?.[0]?.message?.content ?? "No response from AI provider."},{headers:cors});
  } catch (_) { return Response.json({error:"Invalid request"},{status:400,headers:cors}); }
 }
};
