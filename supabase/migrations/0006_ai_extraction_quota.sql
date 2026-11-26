create table if not exists public.ai_extraction_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  usage_day date not null default current_date,
  request_count integer not null default 0 check (request_count >= 0),
  primary key(user_id, usage_day)
);
alter table public.ai_extraction_usage enable row level security;

-- 30 extraction calls per user per UTC day; service-role only.
create or replace function public.consume_ai_extraction_quota(p_user_id uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
declare v_count integer;
begin
  if auth.uid() is not null and auth.uid() <> p_user_id then raise exception 'Not authorized'; end if;
  insert into public.ai_extraction_usage(user_id, usage_day, request_count)
  values(p_user_id, (now() at time zone 'utc')::date, 1)
  on conflict(user_id, usage_day) do update
    set request_count = public.ai_extraction_usage.request_count + 1
  returning request_count into v_count;
  return v_count <= 30;
end; $$;
revoke all on function public.consume_ai_extraction_quota(uuid) from public;
grant execute on function public.consume_ai_extraction_quota(uuid) to service_role;
