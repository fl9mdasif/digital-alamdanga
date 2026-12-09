-- Digital Alamdanga — 001 schema (MVP1)
-- Run in Supabase SQL Editor FIRST, then 002_rls.sql, then storage.sql, then seeds.

create extension if not exists pg_trgm;

-- ---------- enums ----------
create type user_role     as enum ('user', 'admin');
create type area_type     as enum ('municipality', 'union');
create type sector_type   as enum ('govt', 'private');
create type source_type   as enum ('govt', 'ugc', 'import');
create type review_status as enum ('pending', 'approved', 'rejected');
create type rental_type   as enum ('house', 'flat', 'shop', 'other');
create type report_status as enum ('open', 'resolved');

-- ---------- helpers ----------
create or replace function set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

-- ---------- profiles (mirrors auth.users) ----------
create table profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  name       text,
  email      text,
  phone      text,
  avatar_url text,
  role       user_role not null default 'user',
  created_at timestamptz not null default now()
);

-- auto-create profile on Google sign-in
create or replace function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, name, email, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'),
    new.email,
    new.raw_user_meta_data->>'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();

-- ---------- areas ----------
create table areas (
  id         serial primary key,
  type       area_type not null,
  name_bn    text not null,
  name_en    text not null,
  ward       int,
  sort_order int not null default 0,
  unique (type, name_en)
);

-- ---------- categories / subcategories (data-driven, admin-managed) ----------
create table categories (
  id           serial primary key,
  sector       sector_type not null,
  name_bn      text not null,
  name_en      text not null,
  icon         text,
  color        text,
  show_on_home boolean not null default false,
  sort_order   int not null default 0,
  unique (sector, name_en)
);

create table subcategories (
  id          serial primary key,
  category_id int not null references categories(id) on delete cascade,
  name_bn     text not null,
  name_en     text not null,
  sort_order  int not null default 0,
  unique (category_id, name_en)
);

-- ---------- listings ----------
create table listings (
  id               uuid primary key default gen_random_uuid(),
  owner_id         uuid references profiles(id) on delete set null,
  source           source_type not null default 'ugc',
  name_bn          text,
  name_en          text,
  mobile           text not null,                 -- TEXT: keep leading zero
  whatsapp         text,
  facebook         text,
  website          text,
  category_id      int not null references categories(id),
  subcategory_id   int references subcategories(id),
  area_id          int not null references areas(id),
  ward             text,
  full_address     text,
  maps_link        text,
  lat              double precision,
  lng              double precision,
  opening_hours    text,
  description      text,
  status           review_status not null default 'pending',
  rejection_reason text,
  is_popular       boolean not null default false,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  constraint listings_name_required check (
    coalesce(nullif(trim(name_bn), ''), nullif(trim(name_en), '')) is not null
  ),
  constraint listings_mobile_required check (length(trim(mobile)) > 0)
);

create index listings_status_idx   on listings (status);
create index listings_category_idx on listings (category_id, subcategory_id);
create index listings_area_idx     on listings (area_id);
create index listings_owner_idx    on listings (owner_id);
create index listings_popular_idx  on listings (is_popular) where is_popular;
create index listings_name_bn_trgm on listings using gin (name_bn gin_trgm_ops);
create index listings_name_en_trgm on listings using gin (name_en gin_trgm_ops);
-- import dedupe guard (same number + same name = duplicate)
create unique index listings_dedupe_idx
  on listings (mobile, lower(coalesce(name_bn, name_en)));

create trigger listings_updated_at before update on listings
  for each row execute function set_updated_at();

-- ---------- rentals (To-Let) ----------
create table rentals (
  id               uuid primary key default gen_random_uuid(),
  owner_id         uuid not null references profiles(id) on delete cascade,
  type             rental_type not null default 'house',
  title            text not null,
  rent             numeric,
  area_id          int not null references areas(id),
  address          text,
  lat              double precision,
  lng              double precision,
  contact          text not null,                 -- TEXT: keep leading zero
  description      text,
  photos           text[] not null default '{}',
  status           review_status not null default 'pending',
  rejection_reason text,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create index rentals_status_idx on rentals (status);
create index rentals_area_idx   on rentals (area_id);
create index rentals_owner_idx  on rentals (owner_id);

create trigger rentals_updated_at before update on rentals
  for each row execute function set_updated_at();

-- ---------- banners ----------
create table banners (
  id         serial primary key,
  image_url  text not null,
  link       text,
  placement  text not null default 'home_top',
  sort_order int not null default 0,
  active     boolean not null default true
);

-- ---------- correction requests (wrong-number reports; anonymous allowed) ----------
create table correction_reqs (
  id               serial primary key,
  listing_id       uuid not null references listings(id) on delete cascade,
  reported_field   text,
  message          text,
  reporter_contact text,
  status           report_status not null default 'open',
  created_at       timestamptz not null default now()
);

create index correction_reqs_status_idx on correction_reqs (status);

-- ---------- favorites ----------
create table favorites (
  user_id    uuid not null references profiles(id) on delete cascade,
  listing_id uuid not null references listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);
