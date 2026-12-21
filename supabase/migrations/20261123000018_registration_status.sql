-- Het aanmeldformulier ziet vóór het invullen of aanmelden nog open is (alleen een ja/nee en de startdatum).
create or replace function registration_status() returns json
language sql security definer stable set search_path = public as $$
  select json_build_object('open', today_nl() < start_date, 'start', start_date) from challenge
$$;
revoke execute on function registration_status() from public;
grant execute on function registration_status() to anon, authenticated, service_role;
