-- Preserve the previous UUID references while aligning new bookings with sessions.id (bigint).
-- Existing legacy bookings are intentionally left without a current session_id.

begin;

alter table public.bookings rename column session_id to legacy_session_id;
alter table public.bookings alter column legacy_session_id drop not null;
alter table public.bookings add column session_id bigint;
alter table public.bookings
  add constraint bookings_session_id_current_fkey
  foreign key (session_id) references public.sessions (id) on delete cascade;

drop index if exists public.bookings_session_id_idx;
create index bookings_session_id_idx on public.bookings (session_id);
drop index if exists public.bookings_active_unique;
create unique index bookings_active_unique
  on public.bookings (user_id, session_id)
  where status = 'confirmed' and session_id is not null;

-- Keep the booking triggers aligned with the new bigint session_id. Older
-- installs may still have trigger functions that expect UUID session IDs.
create or replace function public.enforce_session_capacity()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  seats_left integer;
begin
  select s.capacity - (
    select count(*)
    from public.bookings b
    where b.session_id = s.id
      and b.status = 'confirmed'
      and b.id <> new.id
  )
  into seats_left
  from public.sessions s
  where s.id = new.session_id;

  if seats_left is not null and seats_left <= 0 and new.status = 'confirmed' then
    raise exception 'This session is already full.' using errcode = 'check_violation';
  end if;

  return new;
end;
$$;

drop trigger if exists bookings_enforce_capacity on public.bookings;
create trigger bookings_enforce_capacity
  before insert or update of status on public.bookings
  for each row
  when (new.status = 'confirmed')
  execute function public.enforce_session_capacity();

create or replace function public.refresh_session_fullness()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  affected bigint[];
begin
  if tg_op = 'DELETE' then
    affected := array[old.session_id];
  elsif tg_op = 'UPDATE' then
    affected := array[old.session_id, new.session_id];
  else
    affected := array[new.session_id];
  end if;

  update public.sessions s
  set
    booked_count = (
      select count(*)
      from public.bookings b
      where b.session_id = s.id and b.status = 'confirmed'
    ),
    is_full = (
      select count(*)
      from public.bookings b
      where b.session_id = s.id and b.status = 'confirmed'
    ) >= s.capacity
  where s.id = any (affected);

  return null;
end;
$$;

drop trigger if exists bookings_refresh_fullness on public.bookings;
create trigger bookings_refresh_fullness
  after insert or update or delete on public.bookings
  for each row execute function public.refresh_session_fullness();

notify pgrst, 'reload schema';
commit;
