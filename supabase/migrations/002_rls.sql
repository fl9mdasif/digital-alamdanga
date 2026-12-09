-- Digital Alamdanga — 002 RLS & guards. Run AFTER 001_schema.sql.
-- Model: public reads approved data; signed-in users submit (always 'pending');
-- admins manage everything. Service role / SQL Editor (auth.uid() is null) bypass guards.

-- ---------- admin helper ----------
create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin');
$$;

-- ---------- guards (cannot be bypassed from the client) ----------
create or replace function guard_listing() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or is_admin() then
    return new;                                   -- service role / SQL editor / admin
  end if;

  if tg_op = 'INSERT' then
    new.owner_id         := auth.uid();
    new.source           := 'ugc';
    new.status           := 'pending';
    new.rejection_reason := null;
    new.is_popular       := false;
  else
    new.owner_id         := old.owner_id;
    new.source           := old.source;
    new.is_popular       := old.is_popular;
    new.status           := 'pending';            -- any owner edit goes back to review
    new.rejection_reason := null;
  end if;
  return new;
end $$;

create trigger listings_guard before insert or update on listings
  for each row execute function guard_listing();

create or replace function guard_rental() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null or is_admin() then
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.owner_id         := auth.uid();
    new.status           := 'pending';
    new.rejection_reason := null;
  else
    new.owner_id         := old.owner_id;
    new.status           := 'pending';
    new.rejection_reason := null;
  end if;
  return new;
end $$;

create trigger rentals_guard before insert or update on rentals
  for each row execute function guard_rental();

-- users must not promote themselves
create or replace function guard_profile() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not is_admin() then
    new.role := old.role;
    new.id   := old.id;
  end if;
  return new;
end $$;

create trigger profiles_guard before update on profiles
  for each row execute function guard_profile();

-- ---------- enable RLS ----------
alter table profiles        enable row level security;
alter table areas           enable row level security;
alter table categories      enable row level security;
alter table subcategories   enable row level security;
alter table listings        enable row level security;
alter table rentals         enable row level security;
alter table banners         enable row level security;
alter table correction_reqs enable row level security;
alter table favorites       enable row level security;

-- ---------- profiles ----------
create policy profiles_select on profiles for select
  using (id = auth.uid() or is_admin());
create policy profiles_update on profiles for update
  using (id = auth.uid() or is_admin())
  with check (id = auth.uid() or is_admin());

-- ---------- reference data: public read, admin write ----------
create policy areas_read  on areas  for select using (true);
create policy areas_admin on areas  for all using (is_admin()) with check (is_admin());

create policy categories_read  on categories for select using (true);
create policy categories_admin on categories for all using (is_admin()) with check (is_admin());

create policy subcategories_read  on subcategories for select using (true);
create policy subcategories_admin on subcategories for all using (is_admin()) with check (is_admin());

create policy banners_read  on banners for select using (active or is_admin());
create policy banners_admin on banners for all using (is_admin()) with check (is_admin());

-- ---------- listings ----------
create policy listings_read on listings for select
  using (status = 'approved' or owner_id = auth.uid() or is_admin());

create policy listings_insert on listings for insert
  to authenticated
  with check (owner_id = auth.uid() or is_admin());

create policy listings_update on listings for update
  to authenticated
  using (owner_id = auth.uid() or is_admin())
  with check (owner_id = auth.uid() or is_admin());

create policy listings_delete on listings for delete
  to authenticated
  using (owner_id = auth.uid() or is_admin());

-- ---------- rentals ----------
create policy rentals_read on rentals for select
  using (status = 'approved' or owner_id = auth.uid() or is_admin());

create policy rentals_insert on rentals for insert
  to authenticated
  with check (owner_id = auth.uid() or is_admin());

create policy rentals_update on rentals for update
  to authenticated
  using (owner_id = auth.uid() or is_admin())
  with check (owner_id = auth.uid() or is_admin());

create policy rentals_delete on rentals for delete
  to authenticated
  using (owner_id = auth.uid() or is_admin());

-- ---------- correction requests: anyone may report, only admin reads/resolves ----------
create policy correction_insert on correction_reqs for insert
  to anon, authenticated
  with check (status = 'open');
create policy correction_admin on correction_reqs for all
  using (is_admin()) with check (is_admin());

-- ---------- favorites: own only ----------
create policy favorites_own on favorites for all
  to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
