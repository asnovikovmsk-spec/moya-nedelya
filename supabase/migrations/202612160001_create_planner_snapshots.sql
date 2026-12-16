-- «Моя неделя»: один защищённый снимок состояния на пользователя.
-- Скрипт можно повторно выполнять без потери данных.

create table if not exists public.planner_snapshots (
  user_id uuid primary key references auth.users(id) on delete cascade,
  payload jsonb not null,
  schema_version integer not null default 1,
  updated_at timestamptz not null default now()
);

alter table public.planner_snapshots enable row level security;

revoke all on table public.planner_snapshots from anon;
grant select, insert, update, delete on table public.planner_snapshots
  to authenticated;

drop policy if exists "Users read only their planner" on public.planner_snapshots;
create policy "Users read only their planner"
  on public.planner_snapshots
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users create only their planner" on public.planner_snapshots;
create policy "Users create only their planner"
  on public.planner_snapshots
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users update only their planner" on public.planner_snapshots;
create policy "Users update only their planner"
  on public.planner_snapshots
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users delete only their planner" on public.planner_snapshots;
create policy "Users delete only their planner"
  on public.planner_snapshots
  for delete
  to authenticated
  using ((select auth.uid()) = user_id);

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'planner_snapshots'
  ) then
    alter publication supabase_realtime add table public.planner_snapshots;
  end if;
end
$$;

