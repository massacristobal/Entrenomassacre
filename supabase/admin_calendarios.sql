-- Los administradores pueden ver (solo ver) los calendarios de todas las personas.
-- Requiere haber corrido antes admin_equipo.sql.
-- Pegar en Supabase → SQL Editor → Run. Se puede correr más de una vez sin problema.
--
-- Las tablas sessions y days siguen siendo privadas: esta función es la única puerta,
-- y rechaza a quien no sea administrador. No entrega pesos, hábitos ni tests, y de las
-- sesiones ligadas a un día de la rutina no entrega las notas.
create or replace function public.admin_calendar(p_from date, p_to date) returns jsonb
  language plpgsql stable security definer set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Solo administradores' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'user_id', u.id,
      'email', u.email,
      'name', u.raw_user_meta_data->>'full_name',
      'joined', (u.created_at at time zone 'America/Santiago')::date,
      'last_session', (select max(s.session_date::date) from public.sessions s where s.user_id = u.id),
      'days', coalesce((
        select jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name, 'day_type', d.day_type, 'weekdays', d.weekdays) order by d.sort_order)
        from public.days d where d.user_id = u.id), '[]'::jsonb),
      'sessions', coalesce((
        select jsonb_agg(jsonb_build_object('session_date', s.session_date::date, 'day_id', s.day_id, 'day_type', s.day_type,
          -- sin día asociado, la primera parte de la nota es el nombre de la sesión
          'notes', case when s.day_id is null then split_part(s.notes, ' — ', 1) end) order by s.session_date)
        from public.sessions s
        where s.user_id = u.id and s.session_date::date between p_from and p_to), '[]'::jsonb)
    ) order by u.created_at)
    from auth.users u
    where u.email_confirmed_at is not null
  ), '[]'::jsonb);
end $$;
revoke all on function public.admin_calendar(date, date) from public, anon;
grant execute on function public.admin_calendar(date, date) to authenticated;
