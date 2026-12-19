-- Run this once in the SQL Editor for the Supabase project in index.html.
-- If the earlier session-token schema exists, keep it under a legacy name
-- and create this owner-scoped table for Supabase anonymous-auth users.

do $$
begin
  if to_regclass('public.daily_reflections') is not null
     and to_regclass('public.daily_reflections_legacy') is null
     and not exists (
       select 1 from information_schema.columns
       where table_schema = 'public'
         and table_name = 'daily_reflections'
         and column_name = 'user_id'
     ) then
    alter table public.daily_reflections rename to daily_reflections_legacy;
  end if;
end $$;

create table if not exists public.daily_reflections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  reflection_date date not null,
  focus text not null check (focus in ('daily', 'creative', 'ambition', 'calm', 'confidence', 'joy')),
  daily_thought text not null check (char_length(daily_thought) <= 650),
  messages jsonb not null default '[]'::jsonb check (jsonb_typeof(messages) = 'array'),
  interaction_count integer not null default 0 check (interaction_count between 0 and 12),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, reflection_date)
);

alter table public.daily_reflections enable row level security;
revoke all on table public.daily_reflections from anon;
grant select, insert, update on table public.daily_reflections to authenticated;

drop policy if exists daily_reflections_owner_only on public.daily_reflections;
create policy daily_reflections_owner_only
  on public.daily_reflections
  for all
  to authenticated
  using (
    user_id = (select auth.uid())
    and (select (auth.jwt() ->> 'is_anonymous')::boolean) is true
  )
  with check (
    user_id = (select auth.uid())
    and (select (auth.jwt() ->> 'is_anonymous')::boolean) is true
  );
