-- Replace YOUR_SUPABASE_URL and YOUR_CRON_SECRET first. Checks reminders every 5 minutes.
create extension if not exists pg_cron;
-- Replace YOUR_SUPABASE_URL and YOUR_CRON_SECRET first. Checks reminders every 5 minutes.
create extension if not exists pg_net;

select cron.schedule('send-reminders','*/5 * * * *',$$ select net.http_post(
 url:='YOUR_SUPABASE_URL/functions/v1/remind',
 headers:='{"x-cron-secret":"YOUR_CRON_SECRET"}'::jsonb) $$);
