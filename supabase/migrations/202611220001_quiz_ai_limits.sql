-- Jalankan sekali lewat SQL Editor Supabase sebelum deploy quiz-proxy.
begin;
create table if not exists public.quiz_ai_limits (
  scope text primary key,
  window_started timestamptz not null,
  requests integer not null default 0 check (requests >= 0)
);
alter table public.quiz_ai_limits enable row level security;
revoke all on public.quiz_ai_limits from public, anon, authenticated;

create or replace function public.claim_quiz_ai_request(p_room_code text)
returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  minute_start timestamptz := pg_catalog.date_trunc('minute', pg_catalog.now());
  day_start timestamptz := pg_catalog.date_trunc('day', pg_catalog.now() at time zone 'UTC') at time zone 'UTC';
  user_scope text;
begin
  if caller is null or not exists (
    select 1 from public.rooms where code = p_room_code and host_id = caller
  ) then
    raise exception 'Only the room host can create questions' using errcode = '42501';
  end if;
  -- Serialize these tiny counter updates across Edge Function instances.
  perform pg_catalog.pg_advisory_xact_lock(91402741125::bigint);
  user_scope := 'user:' || caller::text;
  insert into public.quiz_ai_limits(scope, window_started, requests) values
    (user_scope, minute_start, 0), ('global:minute', minute_start, 0), ('global:day', day_start, 0)
    on conflict (scope) do nothing;
  update public.quiz_ai_limits set window_started = minute_start, requests = 0
    where scope in (user_scope, 'global:minute') and window_started < minute_start;
  update public.quiz_ai_limits set window_started = day_start, requests = 0
    where scope = 'global:day' and window_started < day_start;
  -- Defaults: 8 requests/host/minute, 40/project/minute, 1000/project/day.
  if exists (select 1 from public.quiz_ai_limits where
      (scope = user_scope and requests >= 8) or
      (scope = 'global:minute' and requests >= 40) or
      (scope = 'global:day' and requests >= 1000)) then
    return false;
  end if;
  update public.quiz_ai_limits set requests = requests + 1
    where scope in (user_scope, 'global:minute', 'global:day');
  return true;
end;
$$;
revoke all on function public.claim_quiz_ai_request(text) from public, anon;
grant execute on function public.claim_quiz_ai_request(text) to authenticated;
commit;
