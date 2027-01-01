-- Repoint booking triggers at the current bigint sessions table and remove
-- the enrollment trigger left over from the legacy UUID schema.
begin;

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

-- This old trigger expects tutoring_sessions UUIDs and duplicates the current
-- capacity/fullness behavior. Keep the legacy booking data, remove only trigger.
drop trigger if exists on_booking_enrollment on public.bookings;

notify pgrst, 'reload schema';
commit;
