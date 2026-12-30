-- Aanmelden kan vóór de start gesloten worden (registration_until); het formulier toont dan de juiste tekst.
create or replace function registration_status() returns json
language sql security definer stable set search_path = public as $$
  select json_build_object('open', today_nl() < coalesce(registration_until, start_date), 'start', start_date,
                           'started', today_nl() >= start_date) from challenge
$$;
create or replace function register(p_name text, p_email text, p_consent boolean) returns text
language plpgsql security definer set search_path = public as $$
declare nm text := regexp_replace(trim(coalesce(p_name, '')), '\s+', ' ', 'g');
        em text := lower(trim(coalesce(p_email, '')));
        hdr json := nullif(current_setting('request.headers', true), '')::json;
        ip text := coalesce(nullif(trim(split_part(hdr->>'x-forwarded-for', ',', 1)), ''), hdr->>'x-real-ip', '?');
begin
  if today_nl() >= (select coalesce(registration_until, start_date) from challenge) then raise exception 'Aanmelden is gesloten'; end if;
  if length(nm) < 2 or length(nm) > 60 or nm ~ '[<>{}\\]' then raise exception 'Vul je naam in (2 tot 60 tekens)'; end if;
  if em !~* '^[^@[:space:]]+@[^@[:space:]]+\.[a-z]{2,}$' or length(em) > 120 then raise exception 'Vul een geldig e-mailadres in'; end if;
  if coalesce(p_consent, false) is not true then raise exception 'Geef toestemming voor het gebruik van je gegevens'; end if;
  if (select count(*) from registrations where created_ip = ip and created_at > now() - interval '1 hour') >= 10 then
    raise exception 'Te veel aanmeldingen vanaf dit adres. Probeer het over een uur opnieuw.';
  end if;
  insert into registrations (name, email, consent_at, created_ip) values (nm, em, now(), ip)
  on conflict (email) do nothing;
  return 'aangemeld';
end $$;
revoke execute on function registration_status(), register(text, text, boolean) from public;
grant execute on function registration_status(), register(text, text, boolean) to anon, authenticated, service_role;
