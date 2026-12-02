-- Alleen wie op de aanmeldlijst staat, krijgt een account (Supabase Auth hook "Before User Created").
-- Inschakelen: Supabase → Authentication → Hooks → Before User Created → Postgres → public.hook_only_registered
create function public.hook_only_registered(event jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare em text := lower(trim(coalesce(event->'user'->>'email', '')));
begin
  if exists (select 1 from registrations where email = em) then return '{}'::jsonb; end if;
  return jsonb_build_object('error', jsonb_build_object('http_code', 403,
    'message', 'Niet aangemeld: meld je eerst aan via het aanmeldformulier'));
end $$;
revoke all on function public.hook_only_registered(jsonb) from public, anon, authenticated;
grant execute on function public.hook_only_registered(jsonb) to supabase_auth_admin;
grant usage on schema public to supabase_auth_admin;
grant select on table public.registrations to supabase_auth_admin;
