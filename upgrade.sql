-- 1) Run after schema.sql
alter table reminders add column if not exists key text not null default gen_random_uuid()::text;
create unique index if not exists reminders_key on reminders(user_id,key);
