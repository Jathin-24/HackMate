-- HackMate V1.5 discovery metadata and server-side cache/rate limiting.
alter table public.hackathons
  add column if not exists category text,
  add column if not exists event_mode text check (event_mode is null or event_mode in ('online','offline','hybrid')),
  add column if not exists location text,
  add column if not exists technology text,
  add column if not exists team_size_min integer check (team_size_min is null or team_size_min >= 1),
  add column if not exists team_size_max integer check (team_size_max is null or team_size_max >= 1),
  add column if not exists verification_status text not null default 'awaiting_verification'
    check (verification_status in ('platform_published','organizer_verified','externally_discovered','awaiting_verification')),
  add column if not exists imported_from_url text,
  add column if not exists imported_at timestamptz,
  add column if not exists project_url text,
  add column if not exists achievement text;

create table if not exists public.discovery_cache (
  cache_key text primary key,
  provider text not null,
  payload jsonb not null,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);
create index if not exists discovery_cache_expiry_idx on public.discovery_cache(expires_at);

create table if not exists public.discovery_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  window_started_at timestamptz not null,
  request_count integer not null default 0 check (request_count >= 0),
  primary key(user_id, window_started_at)
);

-- Atomic fixed-window limiter: 10 searches / 15 minutes / user.
create or replace function public.consume_discovery_quota(p_user_id uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_window timestamptz := date_trunc('hour', now()) + floor(extract(minute from now()) / 15)::int * interval '15 minutes';
  v_count integer;
begin
  if auth.uid() is not null and auth.uid() <> p_user_id then raise exception 'Not authorized'; end if;
  insert into public.discovery_usage(user_id, window_started_at, request_count)
  values(p_user_id, v_window, 1)
  on conflict(user_id, window_started_at) do update
    set request_count = public.discovery_usage.request_count + 1
  returning request_count into v_count;
  return v_count <= 10;
end; $$;
revoke all on function public.consume_discovery_quota(uuid) from public;
grant execute on function public.consume_discovery_quota(uuid) to service_role;

alter table public.discovery_cache enable row level security;
alter table public.discovery_usage enable row level security;
-- No client policies: only the trusted Edge Function service role can access these tables.
