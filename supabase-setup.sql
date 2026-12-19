-- NextStop: private, per-account cloud synchronization
create table if not exists public.nextstop_trips (
  id text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  deleted boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);
alter table public.nextstop_trips enable row level security;
revoke all on table public.nextstop_trips from anon;
grant select, insert, update, delete on table public.nextstop_trips to authenticated;
drop policy if exists "select own" on public.nextstop_trips;
drop policy if exists "insert own" on public.nextstop_trips;
drop policy if exists "update own" on public.nextstop_trips;
drop policy if exists "delete own" on public.nextstop_trips;
create policy "select own" on public.nextstop_trips for select to authenticated using ((select auth.uid()) = user_id);
create policy "insert own" on public.nextstop_trips for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "update own" on public.nextstop_trips for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "delete own" on public.nextstop_trips for delete to authenticated using ((select auth.uid()) = user_id);
