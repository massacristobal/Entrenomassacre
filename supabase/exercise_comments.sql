-- Comentarios por ejercicio (molestia, técnica u otro).
-- Requiere haber corrido antes admin_equipo.sql.
-- Pegar en Supabase → SQL Editor → Run. Se puede correr más de una vez sin problema.
-- Cada persona ve, escribe y borra solo los suyos; los administradores además pueden leer los de todos.
create table if not exists public.exercise_comments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  ex_key text not null,            -- mismo ejercicio aunque esté en otro día o se copie de nuevo
  exercise_name text not null,
  kind text not null check (kind in ('molestia','tecnica','otro')),
  body text not null check (char_length(body) between 1 and 500),
  created_at timestamptz not null default now()
);
create index if not exists exercise_comments_user_date on public.exercise_comments (user_id, created_at desc);

alter table public.exercise_comments enable row level security;
drop policy if exists "cada usuario ve sus comentarios y el admin todos" on public.exercise_comments;
create policy "cada usuario ve sus comentarios y el admin todos" on public.exercise_comments
  for select to authenticated using (auth.uid() = user_id or public.is_admin());
drop policy if exists "cada usuario escribe sus comentarios" on public.exercise_comments;
create policy "cada usuario escribe sus comentarios" on public.exercise_comments
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "cada usuario borra sus comentarios" on public.exercise_comments;
create policy "cada usuario borra sus comentarios" on public.exercise_comments
  for delete to authenticated using (auth.uid() = user_id);
revoke all on public.exercise_comments from anon, authenticated;
grant select, insert, delete on public.exercise_comments to authenticated;
