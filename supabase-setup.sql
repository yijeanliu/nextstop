-- NextStop: account sync and family trip sharing
create table if not exists public.nextstop_trips (
  id text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  deleted boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

create table if not exists public.nextstop_trip_shares (
  owner_id uuid not null,
  trip_id text not null,
  member_email text not null,
  role text not null default 'editor' check (role in ('editor','viewer')),
  created_at timestamptz not null default now(),
  primary key (owner_id, trip_id, member_email),
  foreign key (owner_id, trip_id) references public.nextstop_trips(user_id, id) on delete cascade,
  check (member_email = lower(btrim(member_email)))
);

alter table public.nextstop_trips enable row level security;
alter table public.nextstop_trip_shares enable row level security;
revoke all on table public.nextstop_trips from anon;
revoke all on table public.nextstop_trip_shares from anon;
grant select, insert, update, delete on table public.nextstop_trips to authenticated;
grant select, insert, update, delete on table public.nextstop_trip_shares to authenticated;

drop policy if exists "select own" on public.nextstop_trips;
drop policy if exists "insert own" on public.nextstop_trips;
drop policy if exists "update own" on public.nextstop_trips;
drop policy if exists "delete own" on public.nextstop_trips;
drop policy if exists "select accessible trips" on public.nextstop_trips;
drop policy if exists "update accessible trips" on public.nextstop_trips;
drop policy if exists "select accessible shares" on public.nextstop_trip_shares;
drop policy if exists "insert shares as owner" on public.nextstop_trip_shares;
drop policy if exists "update shares as owner" on public.nextstop_trip_shares;
drop policy if exists "delete shares as owner or member" on public.nextstop_trip_shares;

create policy "select accessible trips" on public.nextstop_trips for select to authenticated using (
  (select auth.uid()) = user_id or exists (
    select 1 from public.nextstop_trip_shares s
    where s.owner_id = user_id and s.trip_id = id
      and s.member_email = lower(coalesce((select auth.jwt()) ->> 'email',''))
  )
);
create policy "insert own" on public.nextstop_trips for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "update accessible trips" on public.nextstop_trips for update to authenticated using (
  (select auth.uid()) = user_id or exists (
    select 1 from public.nextstop_trip_shares s
    where s.owner_id = user_id and s.trip_id = id and s.role = 'editor'
      and s.member_email = lower(coalesce((select auth.jwt()) ->> 'email',''))
  )
) with check (
  (select auth.uid()) = user_id or exists (
    select 1 from public.nextstop_trip_shares s
    where s.owner_id = user_id and s.trip_id = id and s.role = 'editor'
      and s.member_email = lower(coalesce((select auth.jwt()) ->> 'email',''))
  )
);
create policy "delete own" on public.nextstop_trips for delete to authenticated using ((select auth.uid()) = user_id);

create policy "select accessible shares" on public.nextstop_trip_shares for select to authenticated using (
  owner_id = (select auth.uid()) or member_email = lower(coalesce((select auth.jwt()) ->> 'email',''))
);
create policy "insert shares as owner" on public.nextstop_trip_shares for insert to authenticated with check (owner_id = (select auth.uid()));
create policy "update shares as owner" on public.nextstop_trip_shares for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy "delete shares as owner or member" on public.nextstop_trip_shares for delete to authenticated using (
  owner_id = (select auth.uid()) or member_email = lower(coalesce((select auth.jwt()) ->> 'email',''))
);
