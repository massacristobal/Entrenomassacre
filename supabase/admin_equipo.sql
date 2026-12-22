-- Administradores, rutinas del equipo y videos por ejercicio.
-- Pegar en Supabase → SQL Editor → Run. Se puede correr más de una vez sin problema.

-- 1) Quién es administrador. No hay permisos de escritura desde la app:
--    solo se agregan o quitan personas desde este SQL Editor.
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.admins enable row level security;
drop policy if exists "cada usuario ve si es administrador" on public.admins;
create policy "cada usuario ve si es administrador" on public.admins
  for select to authenticated using (auth.uid() = user_id);
revoke all on public.admins from anon, authenticated;
grant select on public.admins to authenticated;

create or replace function public.is_admin() returns boolean
  language sql stable security definer set search_path = ''
  as $$ select exists (select 1 from public.admins where user_id = auth.uid()) $$;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- 2) Rutinas y circuitos del equipo: todos ven lo publicado, solo administradores editan.
create table if not exists public.team_routines (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('plan','circuit')),
  name text not null,
  icon text,
  description text,
  config jsonb not null,           -- plan: { days:[{name, day_type, weekdays, exercises:[...]}] } · circuit: igual que circuits.config
  published boolean not null default false,
  created_by uuid default auth.uid() references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
alter table public.team_routines enable row level security;
drop policy if exists "todos ven lo publicado" on public.team_routines;
create policy "todos ven lo publicado" on public.team_routines
  for select to authenticated using (published or public.is_admin());
drop policy if exists "solo administradores crean" on public.team_routines;
create policy "solo administradores crean" on public.team_routines
  for insert to authenticated with check (public.is_admin());
drop policy if exists "solo administradores editan" on public.team_routines;
create policy "solo administradores editan" on public.team_routines
  for update to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "solo administradores eliminan" on public.team_routines;
create policy "solo administradores eliminan" on public.team_routines
  for delete to authenticated using (public.is_admin());
revoke all on public.team_routines from anon;
grant select, insert, update, delete on public.team_routines to authenticated;

-- 3) Videos de YouTube por ejercicio.
create table if not exists public.exercise_videos (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  keys text[] not null,            -- con qué ejercicios calza: 'db:0662', 'n:flexiones'
  youtube_id text not null check (youtube_id ~ '^[A-Za-z0-9_-]{11}$'),
  vertical boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.exercise_videos enable row level security;
drop policy if exists "todos ven los videos" on public.exercise_videos;
create policy "todos ven los videos" on public.exercise_videos
  for select to authenticated using (true);
drop policy if exists "solo administradores crean videos" on public.exercise_videos;
create policy "solo administradores crean videos" on public.exercise_videos
  for insert to authenticated with check (public.is_admin());
drop policy if exists "solo administradores editan videos" on public.exercise_videos;
create policy "solo administradores editan videos" on public.exercise_videos
  for update to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "solo administradores eliminan videos" on public.exercise_videos;
create policy "solo administradores eliminan videos" on public.exercise_videos
  for delete to authenticated using (public.is_admin());
revoke all on public.exercise_videos from anon;
grant select, insert, update, delete on public.exercise_videos to authenticated;

-- 4) Para sumar un administrador (la persona ya debe tener cuenta en la app), correr aparte:
--    insert into public.admins (user_id)
--      select id from auth.users where lower(email) = lower('correo@ejemplo.com')
--      on conflict do nothing;
--    Para quitarlo:
--    delete from public.admins where user_id = (select id from auth.users where lower(email) = lower('correo@ejemplo.com'));
