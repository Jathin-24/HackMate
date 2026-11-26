-- A task/subtask parent must belong to the same hackathon and owner.
create or replace function public.set_child_owner()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  owner_id uuid;
  parent_owner_id uuid;
  parent_hackathon_id uuid;
begin
  select user_id into owner_id from public.hackathons where id = new.hackathon_id;
  if owner_id is null or owner_id <> auth.uid() then raise exception 'Not authorized'; end if;
  if tg_table_name = 'tasks' and new.parent_id is not null then
    select user_id, hackathon_id into parent_owner_id, parent_hackathon_id
      from public.tasks where id = new.parent_id;
    if parent_owner_id is null or parent_owner_id <> owner_id or parent_hackathon_id <> new.hackathon_id then
      raise exception 'Subtask parent must belong to the same hackathon';
    end if;
  end if;
  new.user_id = owner_id;
  return new;
end; $$;
