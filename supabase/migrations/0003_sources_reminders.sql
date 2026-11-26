-- Source provenance, PDF storage, and task reminder preferences.
alter table public.hackathons add column if not exists source_file_path text;
alter table public.tasks add column if not exists reminder_minutes_before integer not null default 60
  check (reminder_minutes_before in (0, 15, 30, 60, 1440, 2880));

insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values('event-sources', 'event-sources', false, 8388608, array['application/pdf'])
on conflict (id) do update set public=false, file_size_limit=8388608, allowed_mime_types=array['application/pdf'];

drop policy if exists "event source owner insert" on storage.objects;
drop policy if exists "event source owner select" on storage.objects;
drop policy if exists "event source owner delete" on storage.objects;
create policy "event source owner insert" on storage.objects for insert to authenticated
with check (bucket_id='event-sources' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "event source owner select" on storage.objects for select to authenticated
using (bucket_id='event-sources' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "event source owner delete" on storage.objects for delete to authenticated
using (bucket_id='event-sources' and (storage.foldername(name))[1]=auth.uid()::text);
