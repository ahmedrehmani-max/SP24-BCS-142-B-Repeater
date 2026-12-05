-- Student records, mirrored from each device's local SQLite database.
create table if not exists public.students (
  id                  uuid primary key,
  name                text        not null,
  roll_number         text        not null,
  registration_number text        not null,
  email               text        not null default '',
  phone               text        not null default '',
  department          text        not null default '',
  semester            integer     not null default 1,
  address             text        not null default '',
  notes               text        not null default '',
  is_deleted          boolean     not null default false,
  updated_at          timestamptz not null default now(),
  created_at          timestamptz not null default now()
);

-- Sync pulls every row changed since the device's last successful sync.
create index if not exists students_updated_at_idx on public.students (updated_at);
create index if not exists students_roll_number_idx on public.students (roll_number);

alter table public.students enable row level security;

-- The app uses the anon key, so it needs read/write access.
-- A real deployment would scope this to an authenticated user.
drop policy if exists "students are readable" on public.students;
create policy "students are readable"
  on public.students for select using (true);

drop policy if exists "students are writable" on public.students;
create policy "students are writable"
  on public.students for insert with check (true);

drop policy if exists "students are updatable" on public.students;
create policy "students are updatable"
  on public.students for update using (true) with check (true);

-- RLS policies alone are not enough: the anon role also needs table grants.
grant usage on schema public to anon, authenticated;
grant select, insert, update on public.students to anon, authenticated;
