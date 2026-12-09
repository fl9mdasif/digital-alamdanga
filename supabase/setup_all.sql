-- ============================================================
-- Digital Alamdanga — FULL SETUP (paste into Supabase SQL Editor, Run once)
-- Order: schema -> rls -> storage -> seed areas -> seed categories
-- Safe to re-run (seeds use on conflict do nothing).
-- ============================================================

-- ########## 001_schema.sql ##########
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

-- ########## 002_rls.sql ##########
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

-- ########## storage.sql ##########
-- Digital Alamdanga — storage bucket for listing / rental photos.
-- Run AFTER 002_rls.sql.
-- Path convention: <user_id>/<filename>  (first folder = uploader's uid)

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'listing-photos', 'listing-photos', true,
  2097152,                                          -- 2 MB per file (adjust later)
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

create policy "photos public read" on storage.objects for select
  using (bucket_id = 'listing-photos');

create policy "photos upload own folder" on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'listing-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "photos update own" on storage.objects for update
  to authenticated
  using (bucket_id = 'listing-photos' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "photos delete own or admin" on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'listing-photos'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );

-- ########## seed/001_areas.sql ##########
-- Digital Alamdanga — areas seed (municipality + 15 unions). Safe to re-run.
-- Spellings verified 2026-12-09; two flagged for local confirmation (editable from admin):
--   চিৎলা (Banglapedia: চৈথালা), খাসকররা (Banglapedia: খাসকড়া)

insert into areas (type, name_bn, name_en, sort_order) values
  ('municipality', 'আলমডাঙ্গা পৌরসভা', 'Alamdanga Municipality', 0),
  ('union', 'আইলহাঁস',      'Ailhash',     1),
  ('union', 'বেলগাছি',       'Belgachi',    2),
  ('union', 'বরাদি',         'Baradi',      3),
  ('union', 'ভাঙ্গাবাড়ীয়া', 'Bhangbaria',  4),
  ('union', 'চিৎলা',         'Chitla',      5),
  ('union', 'ডাউকি',         'Dauki',       6),
  ('union', 'গাংনী',         'Gangni',      7),
  ('union', 'হারদি',         'Hardi',       8),
  ('union', 'জামজামি',       'Jamjami',     9),
  ('union', 'জেহালা',        'Jehala',      10),
  ('union', 'কালিদাসপুর',    'Kalidashpur', 11),
  ('union', 'খাদিমপুর',      'Khadimpur',   12),
  ('union', 'খাসকররা',       'Khashkorara', 13),
  ('union', 'কুমারী',        'Kumari',      14),
  ('union', 'নাগদহ',         'Nagdah',      15)
on conflict (type, name_en) do nothing;

-- ########## seed/002_categories.sql ##########
-- Digital Alamdanga — categories & subcategories seed. Safe to re-run.
-- Everything here is editable later from the admin dashboard (never hardcode in the app).
--
-- Home grid (4x2 = 8 tiles): the app shows one fixed "সরকারি সেবা" tile (opens sector=govt list)
-- + the 7 categories below flagged show_on_home=true. Others live under "Show more".
-- Bike Haat is Phase 2 and is intentionally NOT seeded here.

-- ============ GOVT (scope §3: 25 categories + emergency numbers) ============
insert into categories (sector, name_bn, name_en, icon, color, show_on_home, sort_order) values
  ('govt', 'জরুরি নম্বর',                      'Emergency Numbers',             'emergency',            '#D64545', false, 0),
  ('govt', 'প্রশাসন',                           'Administration',                'account_balance',      '#1B7A43', false, 1),
  ('govt', 'স্থানীয় সরকার',                    'Local Government',              'location_city',        '#1B7A43', false, 2),
  ('govt', 'পুলিশ',                             'Police',                        'local_police',         '#1F4E8C', false, 3),
  ('govt', 'ফায়ার সার্ভিস',                    'Fire Service',                  'local_fire_department','#D64545', false, 4),
  ('govt', 'সরকারি শিক্ষা',                     'Government Education',          'school',               '#1B7A43', false, 5),
  ('govt', 'শিক্ষা প্রশাসন',                    'Education Administration',      'menu_book',            '#1B7A43', false, 6),
  ('govt', 'স্বাস্থ্য',                          'Government Health',             'local_hospital',       '#D64545', false, 7),
  ('govt', 'পরিবার পরিকল্পনা',                  'Family Planning',               'family_restroom',      '#1B7A43', false, 8),
  ('govt', 'ডাক বিভাগ',                         'Post Office',                   'markunread_mailbox',   '#1B7A43', false, 9),
  ('govt', 'ভূমি',                              'Land',                          'terrain',              '#8A6D3B', false, 10),
  ('govt', 'নিবন্ধন',                           'Registration',                  'how_to_reg',           '#1B7A43', false, 11),
  ('govt', 'কৃষি',                              'Agriculture',                   'agriculture',          '#4C9A2A', false, 12),
  ('govt', 'প্রাণিসম্পদ',                       'Livestock',                     'pets',                 '#8A6D3B', false, 13),
  ('govt', 'মৎস্য',                             'Fisheries',                     'set_meal',             '#1F7A8C', false, 14),
  ('govt', 'নারী ও শিশু',                       'Women & Children',              'child_care',            '#C2528B', false, 15),
  ('govt', 'মানবাধিকার ও সরকারি আইনি সহায়তা',  'Human Rights & Legal Aid',      'gavel',                '#1F4E8C', false, 16),
  ('govt', 'সমাজসেবা',                          'Social Welfare',                'volunteer_activism',   '#C2528B', false, 17),
  ('govt', 'যুব উন্নয়ন',                       'Youth Development',             'groups',               '#F4A825', false, 18),
  ('govt', 'নির্বাচন',                          'Election',                      'ballot',               '#1B7A43', false, 19),
  ('govt', 'বিদ্যুৎ ও জনস্বাস্থ্য প্রকৌশল',     'Electricity & Public Health Eng.','bolt',               '#F4A825', false, 20),
  ('govt', 'অবকাঠামো',                          'Infrastructure',                'engineering',          '#6B7A72', false, 21),
  ('govt', 'খাদ্য ও দুর্যোগ',                   'Food & Disaster',               'food_bank',            '#F4A825', false, 22),
  ('govt', 'পল্লী উন্নয়ন',                     'Rural Development',             'cottage',              '#4C9A2A', false, 23),
  ('govt', 'তথ্য ও পরিসংখ্যান',                 'Information & Statistics',      'insights',             '#1F4E8C', false, 24),
  ('govt', 'অর্থ ও পরিবহন',                     'Finance & Transport',           'train',                '#1F4E8C', false, 25)
on conflict (sector, name_en) do nothing;

insert into subcategories (category_id, name_bn, name_en, sort_order)
select c.id, v.bn, v.en, v.ord
from (values
  ('Administration',  'উপজেলা পরিষদ', 'Upazila Parishad', 1),
  ('Administration',  'ইউএনও অফিস', 'UNO Office', 2),
  ('Local Government','পৌরসভা', 'Municipality', 1),
  ('Local Government','ইউনিয়ন পরিষদ', 'Union Parishad', 2),
  ('Police',          'থানা', 'Police Station', 1),
  ('Police',          'ফাঁড়ি', 'Police Outpost', 2),
  ('Fire Service',    'ফায়ার স্টেশন', 'Fire Station', 1),
  ('Government Education','স্কুল', 'School', 1),
  ('Government Education','কলেজ', 'College', 2),
  ('Education Administration','প্রাথমিক শিক্ষা অফিস', 'Primary Education Office', 1),
  ('Education Administration','মাধ্যমিক শিক্ষা অফিস', 'Secondary Education Office', 2),
  ('Government Health','হাসপাতাল', 'Hospital', 1),
  ('Government Health','কমিউনিটি ক্লিনিক', 'Community Clinic', 2),
  ('Family Planning', 'অফিস', 'Office', 1),
  ('Family Planning', 'কেন্দ্র', 'Centre', 2),
  ('Post Office',     'পোস্ট অফিস', 'Post Office', 1),
  ('Land',            'উপজেলা ভূমি অফিস', 'Upazila Land Office', 1),
  ('Land',            'ইউনিয়ন ভূমি অফিস', 'Union Land Office', 2),
  ('Registration',    'সাব-রেজিস্ট্রি অফিস', 'Sub-Registry Office', 1),
  ('Agriculture',     'কৃষি অফিস', 'Agriculture Office', 1),
  ('Livestock',       'অফিস', 'Office', 1),
  ('Livestock',       'পশু হাসপাতাল', 'Veterinary Hospital', 2),
  ('Fisheries',       'মৎস্য অফিস', 'Fisheries Office', 1),
  ('Women & Children','মহিলা বিষয়ক অফিস', 'Women Affairs Office', 1),
  ('Women & Children','তথ্য আপা', 'Tathya Apa', 2),
  ('Social Welfare',  'উপজেলা সমাজসেবা অফিস', 'Upazila Social Welfare Office', 1),
  ('Youth Development','যুব উন্নয়ন অফিস', 'Youth Development Office', 1),
  ('Election',        'নির্বাচন অফিস', 'Election Office', 1),
  ('Electricity & Public Health Eng.','বিদ্যুৎ অফিস', 'Electricity Office', 1),
  ('Electricity & Public Health Eng.','জনস্বাস্থ্য প্রকৌশল অফিস', 'Public Health Engineering Office', 2),
  ('Infrastructure', 'এলজিইডি', 'LGED', 1),
  ('Infrastructure', 'প্রকৌশল অফিস', 'Engineering Office', 2),
  ('Food & Disaster','খাদ্য অফিস', 'Food Office', 1),
  ('Food & Disaster','প্রকল্প বাস্তবায়ন অফিস', 'Project Implementation Office', 2),
  ('Rural Development','বিআরডিবি', 'BRDB', 1),
  ('Rural Development','সমবায় অফিস', 'Cooperative Office', 2),
  ('Information & Statistics','আইসিটি অফিস', 'ICT Office', 1),
  ('Information & Statistics','পরিসংখ্যান অফিস', 'Statistics Office', 2),
  ('Finance & Transport','হিসাবরক্ষণ অফিস', 'Accounts Office', 1),
  ('Finance & Transport','রাষ্ট্রায়ত্ত ব্যাংক', 'State-owned Bank', 2),
  ('Finance & Transport','রেলস্টেশন', 'Railway Station', 3)
) as v(cat_en, bn, en, ord)
join categories c on c.sector = 'govt' and c.name_en = v.cat_en
on conflict (category_id, name_en) do nothing;

-- ============ PRIVATE ============
insert into categories (sector, name_bn, name_en, icon, color, show_on_home, sort_order) values
  ('private', 'স্বাস্থ্য সেবা',          'Health',              'medical_services', '#D64545', true,  1),
  ('private', 'শিক্ষা প্রতিষ্ঠান',      'Education',           'school',           '#1F4E8C', true,  2),
  ('private', 'মিস্ত্রি ও কারিগর',       'Mistri & Craftsmen',  'construction',     '#F4A825', true,  3),
  ('private', 'ভাড়া (To-Let)',          'To-Let',              'apartment',        '#1B7A43', true,  4),
  ('private', 'আইনজীবী',                 'Lawyers',             'balance',          '#1F4E8C', true,  5),
  ('private', 'ব্যাংক ও আর্থিক সেবা',    'Banks & Finance',     'account_balance_wallet','#1B7A43', true, 6),
  ('private', 'স্থানীয় ব্যবসা',          'Local Business',      'storefront',       '#C2528B', true,  7),
  ('private', 'জিম ও ফিটনেস',            'Gym & Fitness',       'fitness_center',   '#6B7A72', false, 8)
on conflict (sector, name_en) do nothing;

insert into subcategories (category_id, name_bn, name_en, sort_order)
select c.id, v.bn, v.en, v.ord
from (values
  ('Health', 'হাসপাতাল', 'Hospital', 1),
  ('Health', 'ক্লিনিক', 'Clinic', 2),
  ('Health', 'ডায়াগনস্টিক সেন্টার', 'Diagnostic Centre', 3),
  ('Health', 'ডাক্তার', 'Doctor', 4),
  ('Health', 'ফার্মেসি', 'Pharmacy', 5),
  ('Education', 'স্কুল', 'School', 1),
  ('Education', 'কলেজ', 'College', 2),
  ('Education', 'মাদ্রাসা', 'Madrasa', 3),
  ('Education', 'কিন্ডারগার্টেন', 'Kindergarten', 4),
  ('Education', 'কোচিং সেন্টার', 'Coaching Centre', 5),
  ('Education', 'টিউশন', 'Tuition', 6),
  ('Education', 'কম্পিউটার ও ট্রেনিং', 'Computer & Training', 7),
  ('Mistri & Craftsmen', 'রাজমিস্ত্রি', 'Mason', 1),
  ('Mistri & Craftsmen', 'রংমিস্ত্রি', 'Painter', 2),
  ('Mistri & Craftsmen', 'টাইলস মিস্ত্রি', 'Tiles Mistri', 3),
  ('Mistri & Craftsmen', 'ইলেকট্রিশিয়ান', 'Electrician', 4),
  ('Mistri & Craftsmen', 'প্লাম্বার', 'Plumber', 5),
  ('Mistri & Craftsmen', 'অন্যান্য', 'Other', 9),
  ('To-Let', 'বাসা', 'House', 1),
  ('To-Let', 'ফ্ল্যাট', 'Flat', 2),
  ('To-Let', 'দোকান', 'Shop', 3),
  ('To-Let', 'অন্যান্য', 'Other', 9),
  ('Lawyers', 'আইনজীবী', 'Lawyer', 1),
  ('Lawyers', 'আইনি সেবা', 'Legal Service', 2),
  ('Banks & Finance', 'ব্যাংক শাখা', 'Bank Branch', 1),
  ('Banks & Finance', 'এজেন্ট ব্যাংকিং', 'Agent Banking', 2),
  ('Banks & Finance', 'বীমা', 'Insurance', 3),
  ('Banks & Finance', 'এনজিও / ঋণ সংস্থা', 'NGO / Microfinance', 4),
  ('Local Business', 'দোকান', 'Shop', 1),
  ('Local Business', 'রেস্টুরেন্ট ও খাবার', 'Restaurant & Food', 2),
  ('Local Business', 'অনলাইন দোকান', 'Online Shop', 3),
  ('Local Business', 'অন্যান্য সেবা', 'Other Services', 9),
  ('Gym & Fitness', 'জিম', 'Gym', 1),
  ('Gym & Fitness', 'ফিটনেস সেন্টার', 'Fitness Centre', 2)
) as v(cat_en, bn, en, ord)
join categories c on c.sector = 'private' and c.name_en = v.cat_en
on conflict (category_id, name_en) do nothing;
