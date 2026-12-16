-- =====================================================================
-- ScanWise - Supabase database schema
-- Paste this whole file into: Supabase Dashboard > SQL Editor > New query
-- then click "Run". It is safe to run it again (it won't duplicate data).
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. TABLES
-- ---------------------------------------------------------------------

-- One profile per user. "id" is the same id as the auth user.
create table if not exists public.profiles (
  id                 uuid primary key references auth.users (id) on delete cascade,
  full_name          text not null default '',
  avatar_url         text,
  language           text not null default 'fr' check (language in ('fr', 'en', 'ar')),
  -- Diet / health flags used for "Your score"
  diabetic           boolean not null default false,
  vegetarian         boolean not null default false,
  vegan              boolean not null default false,
  halal              boolean not null default false,
  gluten_free        boolean not null default false,
  lactose_intolerant boolean not null default false,
  nut_allergy        boolean not null default false,
  pregnant           boolean not null default false,
  athlete            boolean not null default false,
  weight_loss        boolean not null default false,
  created_at         timestamptz not null default now()
);

-- Every scan (barcode or ingredient photo). One row per scan.
create table if not exists public.scans (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null default auth.uid() references auth.users (id) on delete cascade,
  barcode        text,                       -- null for ingredient photos
  product_name   text not null default '',
  brand          text,
  image_url      text,
  category       text,
  general_score  smallint not null check (general_score between 0 and 100),
  personal_score smallint not null check (personal_score between 0 and 100),
  source         text not null default 'barcode' check (source in ('barcode', 'photo')),
  created_at     timestamptz not null default now()
);
create index if not exists scans_user_date_idx on public.scans (user_id, created_at desc);

-- Products the user hearted. A product can only be a favorite once per user.
create table if not exists public.favorites (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null default auth.uid() references auth.users (id) on delete cascade,
  barcode      text not null,
  product_name text not null default '',
  image_url    text,
  score        smallint not null check (score between 0 and 100),
  created_at   timestamptz not null default now(),
  unique (user_id, barcode)
);

-- Messages of the "chat with the product" screen.
create table if not exists public.chat_messages (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  barcode    text not null,
  role       text not null check (role in ('user', 'assistant')),
  content    text not null,
  created_at timestamptz not null default now()
);
create index if not exists chat_user_barcode_idx
  on public.chat_messages (user_id, barcode, created_at);


-- ---------------------------------------------------------------------
-- 2. ROW LEVEL SECURITY: each user can only read/write their own rows
-- ---------------------------------------------------------------------
-- (select auth.uid()) = the id of the logged-in user.

alter table public.profiles      enable row level security;
alter table public.scans         enable row level security;
alter table public.favorites     enable row level security;
alter table public.chat_messages enable row level security;

-- profiles: read and update only your own profile.
-- (Rows are created by the trigger below; deleting the auth user deletes the profile.)
drop policy if exists "Read own profile" on public.profiles;
create policy "Read own profile" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);

drop policy if exists "Insert own profile" on public.profiles;
create policy "Insert own profile" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = id);

drop policy if exists "Update own profile" on public.profiles;
create policy "Update own profile" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- scans, favorites, chat_messages: full access to your own rows only.
drop policy if exists "Own scans" on public.scans;
create policy "Own scans" on public.scans
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

drop policy if exists "Own favorites" on public.favorites;
create policy "Own favorites" on public.favorites
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

drop policy if exists "Own chat messages" on public.chat_messages;
create policy "Own chat messages" on public.chat_messages
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);


-- ---------------------------------------------------------------------
-- 3. TRIGGER: create the profile automatically when a user signs up
-- ---------------------------------------------------------------------
-- The app sends full_name and language in the sign-up "data"
-- (stored by Supabase in auth.users.raw_user_meta_data).

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer          -- runs with the owner's rights (bypasses RLS)
set search_path = ''      -- security best practice for security definer functions
as $$
begin
  insert into public.profiles (id, full_name, language)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(nullif(new.raw_user_meta_data ->> 'language', ''), 'fr')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();


-- ---------------------------------------------------------------------
-- 4. STORAGE: public "avatars" bucket for profile photos
-- ---------------------------------------------------------------------
-- Files are saved as  avatars/<user id>/avatar.jpg
-- Everyone can see avatars (public bucket); only the owner can upload,
-- replace or delete files in their own folder.

insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do update set public = true;

drop policy if exists "Avatars are public" on storage.objects;
create policy "Avatars are public" on storage.objects
  for select using (bucket_id = 'avatars');

drop policy if exists "Upload own avatar" on storage.objects;
create policy "Upload own avatar" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Update own avatar" on storage.objects;
create policy "Update own avatar" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Delete own avatar" on storage.objects;
create policy "Delete own avatar" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );


-- =====================================================================
-- VERSION 2: health conditions, allergies, Gym, food tracker
-- Already ran version 1? Just run this whole file again: every statement
-- below is safe to re-run ("if not exists" / "drop policy if exists").
-- =====================================================================

-- ---------------------------------------------------------------------
-- 5. NEW PROFILE COLUMNS
-- ---------------------------------------------------------------------
alter table public.profiles
  -- Health conditions
  add column if not exists hypertension     boolean not null default false,
  add column if not exists high_cholesterol boolean not null default false,
  add column if not exists thyroid          boolean not null default false,
  -- Allergies: the 14 major allergens ("gluten", "eggs"…) + custom ones
  add column if not exists allergies        text[] not null default '{}',
  -- Gym profile (null until the user fills the Gym form)
  add column if not exists age              smallint check (age between 10 and 100),
  add column if not exists sex              text check (sex in ('male', 'female')),
  add column if not exists height_cm        numeric(5, 1) check (height_cm between 100 and 250),
  add column if not exists weight_kg        numeric(5, 1) check (weight_kg between 25 and 300),
  add column if not exists target_weight_kg numeric(5, 1) check (target_weight_kg between 25 and 300),
  add column if not exists activity_level   smallint check (activity_level between 1 and 5),
  add column if not exists goal             text check (goal in ('gain', 'lose', 'maintain'));


-- ---------------------------------------------------------------------
-- 6. NEW TABLES
-- ---------------------------------------------------------------------

-- Meal plans written by the ScanWise AI server that the user saved
-- (plan = meals + the sources they come from).
create table if not exists public.meal_plans (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  title      text not null default '',
  kcal       integer not null default 0,
  plan       jsonb not null,                -- { "meals": [ {meal, foods[], kcal, protein, carbs, fat} ] }
  created_at timestamptz not null default now()
);
create index if not exists meal_plans_user_idx on public.meal_plans (user_id, created_at desc);

-- Body weight over time (one value per day).
create table if not exists public.weight_logs (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  weight_kg  numeric(5, 1) not null check (weight_kg between 25 and 300),
  logged_on  date not null default current_date,
  created_at timestamptz not null default now(),
  unique (user_id, logged_on)
);

-- Foods added with "Add to today" (daily calorie / macro tracker).
create table if not exists public.food_logs (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  food_name  text not null,
  grams      numeric(6, 1) not null check (grams > 0),
  kcal       numeric(7, 1) not null default 0,
  protein    numeric(6, 1) not null default 0,
  carbs      numeric(6, 1) not null default 0,
  fat        numeric(6, 1) not null default 0,
  source     text not null default 'local' check (source in ('local', 'openfoodfacts', 'ai')),
  created_at timestamptz not null default now()
);
create index if not exists food_logs_user_date_idx on public.food_logs (user_id, created_at desc);


-- ---------------------------------------------------------------------
-- 7. ROW LEVEL SECURITY for the new tables (own rows only)
-- ---------------------------------------------------------------------
alter table public.meal_plans  enable row level security;
alter table public.weight_logs enable row level security;
alter table public.food_logs   enable row level security;

drop policy if exists "Own meal plans" on public.meal_plans;
create policy "Own meal plans" on public.meal_plans
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

drop policy if exists "Own weight logs" on public.weight_logs;
create policy "Own weight logs" on public.weight_logs
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

drop policy if exists "Own food logs" on public.food_logs;
create policy "Own food logs" on public.food_logs
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);


-- ---------------------------------------------------------------------
-- 8. AI SERVER: general chat, sources and feedback (cahier BF12, BF13, BF18)
-- ---------------------------------------------------------------------
-- Safe to run again: every statement checks what already exists.

-- General nutrition chat: a message without a product has barcode = null.
alter table public.chat_messages alter column barcode drop not null;

-- The sources of each AI answer: [ {title, organisation, date, url} ].
alter table public.chat_messages
  add column if not exists sources jsonb not null default '[]'::jsonb;

-- "Was this answer useful?" (thumbs up / down under an AI answer).
-- The team reads it (dashboard, service role) to improve the knowledge base.
create table if not exists public.ai_feedback (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind       text not null check (kind in ('product', 'chat', 'photo', 'meal_plan')),
  helpful    boolean not null,
  question   text,                                -- chat only
  answer     text not null,
  sources    jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists ai_feedback_user_idx on public.ai_feedback (user_id, created_at desc);

-- RLS: a user can add and read only their own votes (no update, no delete).
alter table public.ai_feedback enable row level security;

drop policy if exists "Insert own feedback" on public.ai_feedback;
create policy "Insert own feedback" on public.ai_feedback
  for insert to authenticated with check ((select auth.uid()) = user_id);

drop policy if exists "Read own feedback" on public.ai_feedback;
create policy "Read own feedback" on public.ai_feedback
  for select to authenticated using ((select auth.uid()) = user_id);
