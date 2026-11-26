-- HackMate V1 schema. Apply with: supabase db push
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.hackathons (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null check (char_length(name) between 1 and 180), organizer text, description text,
 registration_deadline timestamptz, start_date timestamptz, end_date timestamptz,
 eligibility text, team_size text, prizes text, source_url text,
 status text not null default 'active' check(status in ('active','completed','abandoned')),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.tasks (
 id uuid primary key default gen_random_uuid(), hackathon_id uuid not null references public.hackathons(id) on delete cascade,
 user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 parent_id uuid references public.tasks(id) on delete cascade, title text not null check(char_length(title) between 1 and 240),
 description text, priority text not null default 'medium' check(priority in ('low','medium','high','urgent')),
 due_at timestamptz, is_done boolean not null default false, round_name text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.resources (
 id uuid primary key default gen_random_uuid(), hackathon_id uuid not null references public.hackathons(id) on delete cascade,
 user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 title text not null, url text not null, kind text not null default 'link', created_at timestamptz not null default now()
);
create table if not exists public.notes (
 id uuid primary key default gen_random_uuid(), hackathon_id uuid not null references public.hackathons(id) on delete cascade,
 user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 body text not null, created_at timestamptz not null default now()
);
create index if not exists hackathons_user_status_idx on public.hackathons(user_id,status);
create index if not exists tasks_hackathon_due_idx on public.tasks(hackathon_id,due_at);
create index if not exists resources_hackathon_idx on public.resources(hackathon_id);
-- Keep profile rows in sync with Auth users.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = '' as $$
begin insert into public.profiles(id,display_name) values(new.id, coalesce(new.raw_user_meta_data->>'display_name','')); return new; end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
-- Child rows must belong to the same authenticated owner as their parent hackathon.
create or replace function public.set_child_owner() returns trigger language plpgsql security definer set search_path = '' as $$
declare owner_id uuid; begin select user_id into owner_id from public.hackathons where id=new.hackathon_id; if owner_id is null or owner_id <> auth.uid() then raise exception 'Not authorized'; end if; new.user_id=owner_id; return new; end; $$;
create trigger tasks_owner_guard before insert or update on public.tasks for each row execute procedure public.set_child_owner();
create trigger resources_owner_guard before insert or update on public.resources for each row execute procedure public.set_child_owner();
create trigger notes_owner_guard before insert or update on public.notes for each row execute procedure public.set_child_owner();

alter table public.profiles enable row level security;
alter table public.hackathons enable row level security;
alter table public.tasks enable row level security;
alter table public.resources enable row level security;
alter table public.notes enable row level security;
create policy "profile owner select" on public.profiles for select to authenticated using(id=auth.uid());
create policy "profile owner update" on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy "hackathon owner all" on public.hackathons for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "task owner all" on public.tasks for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "resource owner all" on public.resources for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "note owner all" on public.notes for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
