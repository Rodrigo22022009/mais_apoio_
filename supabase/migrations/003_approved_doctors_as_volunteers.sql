-- Add approved doctors to the volunteer roster automatically.

alter table public.profiles
  add column if not exists professional_registration text;

alter table public.profiles
  add column if not exists specialty text;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, name, username, email, phone, professional_registration, specialty, role, status)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)),
    new.raw_user_meta_data->>'username',
    new.email,
    new.raw_user_meta_data->>'phone',
    new.raw_user_meta_data->>'professional_registration',
    new.raw_user_meta_data->>'specialty',
    coalesce(new.raw_user_meta_data->>'role', 'beneficiario'),
    'pending'
  );
  return new;
end;
$$;

create or replace function public.sync_approved_doctor_volunteer()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  if new.role = 'medico' and new.status = 'approved' then
    insert into public.volunteers (
      profile_id, name, specialty, phone, email, registration_number, availability
    )
    values (
      new.id,
      new.name,
      coalesce(nullif(trim(new.specialty), ''), 'Medicina geral'),
      new.phone,
      new.email,
      new.professional_registration,
      'Disponível'
    )
    on conflict (profile_id) do update set
      name = excluded.name,
      specialty = excluded.specialty,
      phone = excluded.phone,
      email = excluded.email,
      registration_number = excluded.registration_number;
  else
    update public.volunteers
    set availability = 'Indisponível'
    where profile_id = new.id;
  end if;
  return new;
end;
$$;

drop trigger if exists sync_approved_doctor_volunteer_trigger on public.profiles;
create trigger sync_approved_doctor_volunteer_trigger
  after update of status, role on public.profiles
  for each row
  when (old.status is distinct from new.status or old.role is distinct from new.role)
  execute procedure public.sync_approved_doctor_volunteer();

insert into public.volunteers (
  profile_id, name, specialty, phone, email, registration_number, availability
)
select
  id,
  name,
  coalesce(nullif(trim(specialty), ''), 'Medicina geral'),
  phone,
  email,
  professional_registration,
  'Disponível'
from public.profiles
where role = 'medico' and status = 'approved'
on conflict (profile_id) do update set
  name = excluded.name,
  specialty = excluded.specialty,
  phone = excluded.phone,
  email = excluded.email,
  registration_number = excluded.registration_number;
