-- Run once in a NEW Supabase project
create table notes(id uuid primary key default gen_random_uuid(),user_id uuid not null default auth.uid(),subject text not null,topic text not null,note_date date not null,body text default '',file_name text,path text,created_at timestamptz default now());
create table events(id uuid primary key default gen_random_uuid(),user_id uuid not null default auth.uid(),title text not null,kind text not null check(kind in('class','event','study','personal')),starts_at timestamptz not null,ends_at timestamptz,repeat_weekly boolean default false,repeat_until date,location text);
create table assignments(id uuid primary key default gen_random_uuid(),user_id uuid not null default auth.uid(),title text not null,description text,subject text,due_at timestamptz not null,priority text default 'medium' check(priority in('low','medium','high')),status text default 'not_started' check(status in('not_started','in_progress','submitted','graded')));
create table reminders(id uuid primary key default gen_random_uuid(),user_id uuid not null default auth.uid(),assignment_id uuid references assignments on delete cascade,event_id uuid references events on delete cascade,message text,remind_at timestamptz not null,sent_at timestamptz);
create table push_subscriptions(endpoint text primary key,user_id uuid not null default auth.uid(),keys jsonb not null);
do $$ declare t text; begin foreach t in array array['notes','events','assignments','reminders','push_subscriptions'] loop
execute format('alter table %I enable row level security',t);
execute format('create policy own on %I for all using(auth.uid()=user_id) with check(auth.uid()=user_id)',t); end loop; end $$;
insert into storage.buckets(id,name,public) values('files','files',false);
create policy own_files on storage.objects for all using(bucket_id='files' and (storage.foldername(name))[1]=auth.uid()::text) with check(bucket_id='files' and (storage.foldername(name))[1]=auth.uid()::text);
