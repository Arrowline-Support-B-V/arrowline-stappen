-- Alleen testproject: wandelafstanden tussen plaatsen, één keer berekend in de browser van een beheerder (OpenStreetMap, voetganger).
-- Daaruit worden de vaste wandelroutes gemaakt die als bestand in de app staan. In productie niet nodig.
create table if not exists route_legs (
  a text not null, b text not null, km numeric not null, poly text not null, created_at timestamptz not null default now(),
  primary key (a, b)
);
alter table route_legs enable row level security;
revoke all on route_legs from anon, authenticated;

create or replace function admin_save_route_leg(p_a text, p_b text, p_km numeric, p_poly text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'Alleen voor beheerders'; end if;
  if p_a !~ '^[a-z]{2,20}$' or p_b !~ '^[a-z]{2,20}$' or p_km is null or p_km <= 0 or p_km > 200 or length(p_poly) > 200000 then raise exception 'Ongeldige route'; end if;
  insert into route_legs (a, b, km, poly) values (p_a, p_b, p_km, p_poly)
  on conflict (a, b) do update set km = excluded.km, poly = excluded.poly, created_at = now();
end $$;
create or replace function admin_route_legs_done() returns setof text
language sql security definer stable set search_path = public as $$ select a || '|' || b from route_legs where is_admin() $$;
revoke execute on function admin_save_route_leg(text, text, numeric, text), admin_route_legs_done() from public, anon;
grant execute on function admin_save_route_leg(text, text, numeric, text), admin_route_legs_done() to authenticated, service_role;
