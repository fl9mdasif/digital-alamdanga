# AGENT.md — Digital Alamdanga

Single source of truth for every developer and AI agent working on this repo.
Read this fully before writing code. Full spec: `.claude/plans/` (Product Spec & Build Plan, MVP1).

---

## 1. Project

**Digital Alamdanga** — a mobile-first **local super-app** for Alamdanga Upazila (Chuadanga, Bangladesh). It puts government offices, emergency numbers, health, education, skilled workers (mistri), rentals (To-Let), and local businesses in one searchable, callable directory.

- **Primary users:** residents of Alamdanga — semi-rural, mixed-literacy, low-bandwidth, Android, often one-handed / first-time smartphone users.
- **The whole point:** find a service → **call it**. ~80% of usage is browse → search → view → call.
- **Geography:** Alamdanga Municipality (9 wards) + 15 unions (seed list below).

**MVP1 (current target):** directory + To-Let, Android/Play Store, public browse+call, self-service business onboarding behind login, admin dashboard.
**Deferred — DO NOT build in MVP1:** Bike Haat (Phase 2: bidding + payments), MVP2 (grocery / multi-vendor / delivery).

---

## 2. Stack

| Part | Tech |
|---|---|
| App | **React Native + Expo** (TypeScript) — Android first, iOS later. Preview via Expo Go (phone) / `expo start --web`; release via EAS cloud build. (Chosen over Flutter because this dev machine's Smart App Control blocks Flutter's unsigned `impellerc.exe`.) |
| Backend | **Supabase** — Postgres · Auth (**Google sign-in** for MVP1) · Storage · (Realtime + Edge Functions reserved for Phase 2) |
| Admin | **Next.js** web dashboard |
| Maps | Google Maps (location, directions, direct call) |
| Payments | **Phase 2 only** — bKash/Nagad via SSLCommerz/aamarPay |

---

## 3. Architecture rules (non-negotiable)

1. **Categories, subcategories, and areas are data-driven and admin-managed — NEVER hardcode them.** Adding "private bank branch" or any new service is an admin action, not a code change. This is what lets 25 structured govt categories and the open private sector (hospital, bank, diagnostic, pharmacy, gym, lawyer, mistri…) coexist.
2. **Data lives in plain Postgres** so we can migrate off Supabase later if scale demands. Don't lock logic into vendor-only features unnecessarily.
3. **RLS enforces access — never bypass it** with the service-role key in client apps. Service role stays server-side only.
4. **Keep MVP1 free of Bike Haat / payment code.** Those tables and flows belong to Phase 2.

---

## 4. Auth & contribution model

Three tiers:
- **Guest (no login):** browse, search, filter, view, call, WhatsApp, open map, submit an *anonymous* "wrong number" correction report.
- **Admin dashboard login = email/password** (Supabase email auth → JWT). The super-admin is created from root `.env` (`SUPER_ADMIN_EMAIL`/`SUPER_ADMIN_PASSWORD`) via `npm run create-admin` in `/admin`, which sets `profiles.role='admin'`. App users still use Google.
- **Registered user (Google sign-in):** all of the above **plus** submit own listings (business/প্রতিষ্ঠান, To-Let, tuition, any non-govt entry), manage own submissions, favorites.
- **Admin:** full CRUD, approval queue, govt data entry, categories/areas/banners.

**UGC lifecycle:** `submit → status=pending → admin reviews → approved (public) | rejected (reason shown to owner)`. Editing an approved/rejected listing re-enters `pending`.
**Govt listings:** admin-created, `status=approved`, `source=govt`, `owner_id=null`.

**RLS summary:**
- `SELECT` listings/rentals: public but only `status='approved'`; owner sees own; admin sees all.
- `INSERT`: authenticated only; force `owner_id = auth.uid()`, force `status='pending'`.
- `UPDATE/DELETE`: owner on own rows (resets to pending) or admin.
- `categories/areas/banners`: public `SELECT`; write = admin only.

---

## 5. Data model (MVP1)

```
users           id · name · phone · email · avatar · role(user|admin) · created_at   (mirrors auth.users)
areas           id · type(municipality|union) · name_bn · name_en · ward · sort_order
categories      id · sector(govt|private) · name_bn · name_en · icon · color · show_on_home · sort_order
subcategories   id · category_id · name_bn · name_en · sort_order
listings        id · owner_id? · source(govt|ugc|import) · name_bn · name_en · mobile · whatsapp
                · facebook · website · category_id · subcategory_id? · area_id · ward · full_address
                · maps_link · lat · lng · opening_hours · description
                · status(pending|approved|rejected) · rejection_reason · is_popular · created_at · updated_at
rentals         id · owner_id · type(house|flat|shop|other) · title · rent · area_id · address
                · lat · lng · contact · description · photos(text[]) · status · created_at
banners         id · image_url · link · placement(home_top) · sort_order · active
correction_reqs id · listing_id · reported_field · message · reporter_contact? · status(open|resolved) · created_at
favorites       user_id · listing_id · created_at
```

**Field rules:**
- **Mandatory:** name in at least one language (`name_bn` or `name_en`) **and** `mobile`. Everything else nullable.
- **IDs are system-generated.**
- **`mobile` is `text`** — preserve the leading zero; never store as a number.
- **De-duplicate on import.**
- **No "verification status" column** in public data.

**Phase 2 tables (do not create yet):** `bikes`, `bids`, `bookings`, `messages`, `payments`.

---

## 6. Design system

**5 UX principles:**
1. **Call is the hero.** Every detail screen has a large, thumb-reachable "কল করুন" button.
2. **Icon + Bangla label everywhere** — never text-only, never English-only.
3. **Big tap targets (≥48dp), large legible type.**
4. **Bangla-first** — default UI language Bangla, English secondary.
5. **Low-bandwidth friendly** — light/lazy images, cached lists, works on weak 3G.

**Tokens (proposed — confirm with final brand):**
- Primary `#1B7A43` (civic green, not WhatsApp green) · Accent `#F4A825` (amber)
- Surface `#FFFFFF` · Background `#F5F7F6` · Text `#1A2420` · Muted `#6B7A72` · Danger `#D64545`
- Type: Bangla = **Hind Siliguri** / Noto Sans Bengali; Latin/numerals = **Inter**. Scale 28/22/18/16/14.
- Shape: 12px card radius, soft elevation, 16px gutter. Icons: one consistent set (Phosphor/Material rounded); category icon stored per-category in DB.

**Home layout (per scope):** top banner + greeting → **4×2 grid of 8 primary services** + Show more/less → Popular Services → Rentals (To-Let) → Mistri/কারিগর. No extra bottom banners.
**Bottom nav:** Home · Search · **+ Add** · Saved · Profile (Add/Saved/Profile trigger login when needed).

---

## 7. Proposed repo layout

```
/app         React Native + Expo app (TypeScript, Expo Router)
/admin       Next.js admin dashboard
/supabase    migrations + seed (areas, categories) + RLS policies
/data        seed Excels + import script + field dictionary/template
/docs        spec, design references
AGENT.md     this file
```

---

## 8. Conventions

- **UI strings Bangla-first;** keep an English fallback where it aids clarity.
- **Secrets never committed.** Supabase anon key is client-safe; **service-role key and any gateway keys are server-only** (admin/Edge Functions) via env vars. No `.env` with real keys in git.
- Preserve leading zeros on phone numbers end to end (import, DB, display, `tel:`).
- Keep categories/areas seedable via `/supabase` so a fresh environment is reproducible.
- Commit style: clear, scoped messages; branch off main for features.

---

## 9. Phases & status

- **Phase 0 — Foundation** *(done)*: Supabase schema + RLS + storage, seed areas + categories, admin email/password auth + create-admin, Expo + Next.js scaffolds. Remaining: import script + template Excel.
- **Phase 1 — MVP1**: app screens (Home, Category, Detail, Search, To-Let, Auth, Add-listing, My submissions, correction report) + admin (govt CRUD, approval queue, categories/areas/banners, rentals mod, correction inbox, users) → Play Store launch.
- **Phase 2 — Bike Haat**: realtime bidding, payment booking, inbox, double-booking prevention.
- **Phase 3 — MVP2**: grocery / multi-vendor / delivery.

---

## 10. Do / Don't for agents

**Do:** honor RLS; keep categories/areas data-driven; preserve leading-zero mobiles; design Bangla-first; keep the Call action prominent; make seeds reproducible.
**Don't:** hardcode categories/areas; build Bike Haat or payment code in MVP1; ship the service-role key to the client; store mobile as a number; add a public "verification status" field; force login for browsing/calling.

---

## 11. Areas seed (verified 2026-12-09)

Municipality: **আলমডাঙ্গা পৌরসভা** (type=municipality, 9 wards).
15 unions (bn / en) — Bangla-first; a few spellings still to be confirmed locally (admin-editable):

| bn | en |
|---|---|
| আইলহাঁস | Ailhash |
| বেলগাছি | Belgachi |
| বরাদি | Baradi |
| ভাঙ্গাবাড়ীয়া | Bhangbaria |
| চিৎলা | Chitla · *(Banglapedia: চৈথালা — confirm)* |
| ডাউকি | Dauki |
| গাংনী | Gangni |
| হারদি | Hardi |
| জামজামি | Jamjami |
| জেহালা | Jehala |
| কালিদাসপুর | Kalidashpur |
| খাদিমপুর | Khadimpur |
| খাসকররা | Khashkorara · *(Banglapedia: খাসকড়া — confirm)* |
| কুমারী | Kumari |
| নাগদহ | Nagdah |

**Still open (deferred by Asif):** brand/logo + whether to keep proposed color/type tokens; To-Let photo count/size limits; admin hosting (Vercel vs Hostinger). Login resolved → **Google sign-in**.

---

## 12. References
- Full spec: `.claude/plans/` → "Digital Alamdanga — Product Spec & Build Plan (MVP1)"
- Scope basis: "Digital Alamdanga — Scope v1.0, 09 Dec 2026"
- Geography: [Banglapedia](https://en.banglapedia.org/index.php/Alamdanga_Upazila) · [Wikipedia](https://en.wikipedia.org/wiki/Alamdanga_Upazila) · [Chuadanga unions](https://en.wikipedia.org/wiki/Union_councils_of_Chuadanga_District) · [citypopulation.de](https://www.citypopulation.de/en/bangladesh/khulna/admin/1807__alamdanga)
