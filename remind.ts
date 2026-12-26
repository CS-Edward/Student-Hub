import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import webpush from "npm:web-push@3.6.7";
const env = (k: string) => Deno.env.get(k)!;
Deno.serve(async (req) => {
  if (!env("CRON_SECRET") || req.headers.get("x-cron-secret") !== env("CRON_SECRET")) return new Response("no", { status: 401 });
  const db = createClient(env("SUPABASE_URL"), env("SUPABASE_SERVICE_ROLE_KEY"));
  const { data, error } = await db.from("reminders").select("*").is("sent_at", null)
    .lte("remind_at", new Date().toISOString()).gte("remind_at", new Date(Date.now() - 864e5).toISOString()).limit(50);
  if (error) return new Response(error.message, { status: 500 });
  let sent = 0;
  for (const r of data) {
    let done = false;
    const { data: u } = await db.auth.admin.getUserById(r.user_id);
    if (u.user?.email && u.user.user_metadata?.prefs?.email !== false) {
      const res = await fetch("https://api.brevo.com/v3/smtp/email", { method: "POST",
        headers: { "api-key": env("BREVO_KEY"), "content-type": "application/json" },
        body: JSON.stringify({ sender: { name: "Student Hub", email: env("SENDER_EMAIL") }, to: [{ email: u.user.email }], subject: "Student Hub reminder", textContent: r.message }) });
      if (res.ok) done = true; else console.log(await res.text());
    }
    const { data: subs } = await db.from("push_subscriptions").select("*").eq("user_id", r.user_id);
    for (const s of subs ?? []) {
      try {
        webpush.setVapidDetails("mailto:" + env("SENDER_EMAIL"), env("VAPID_PUBLIC"), env("VAPID_PRIVATE"));
        await webpush.sendNotification({ endpoint: s.endpoint, keys: s.keys }, r.message);
        done = true;
      } catch (e) { console.log(String(e)); }
    }
    if (done) { await db.from("reminders").update({ sent_at: new Date().toISOString() }).eq("id", r.id); sent++; }
  }
  return new Response("sent " + sent);
});
