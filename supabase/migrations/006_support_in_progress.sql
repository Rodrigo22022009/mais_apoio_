-- Add the in-progress status to existing support records and keep active appointments conflict-safe.
create extension if not exists btree_gist;

alter table public.supports
  drop constraint if exists supports_status_check;

alter table public.supports
  add constraint supports_status_check
  check (status in ('Agendado', 'Em realização', 'Realizado', 'Cancelado'));

alter table public.supports
  drop constraint if exists supports_no_overlapping_volunteer_appointments;

alter table public.supports
  add constraint supports_no_overlapping_volunteer_appointments
  exclude using gist (
    volunteer_id with =,
    tsrange(
      scheduled_at at time zone 'UTC',
      (scheduled_at at time zone 'UTC') + make_interval(mins => duration_minutes)
    ) with &&
  )
  where (volunteer_id is not null and status in ('Agendado', 'Em realização'));

notify pgrst, 'reload schema';