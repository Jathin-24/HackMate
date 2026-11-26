alter table public.hackathons add column if not exists extraction_metadata jsonb not null default '{}'::jsonb;
