# ScanWise

**© 2026 · Made by Rim Jabal & Yassine Jaabouk**

ScanWise is a Flutter app for Android and iOS for people with **type 2 diabetes, high blood pressure or high cholesterol**. You scan the barcode of a food product and get a health score from 0 to 100, a personal score adapted to your disease and diet, allergy alerts, an explanation backed by cited sources, and healthier alternatives. It was built with Moroccan users in mind.

The system has two parts: this **mobile app**, which computes every score and alert on the phone with coded rules, and the **ScanWise AI server** ([`server/`](server/README.md)), an open-source model hosted by the team that answers only from a validated knowledge base and always cites its sources. No data is sent to an external AI service.

University lab project. The code is meant to be simple and easy to read: state is handled with `setState` plus a few small services, and each widget lives in its own file.

---

## 1. Setup

### Requirements
- Flutter **3.35 or newer** (built with 3.47.5, Dart 3.13)
- Android Studio with an Android SDK, or Xcode 15+ on a Mac for iOS
- A real phone is recommended. Emulators have no gyroscope and a fake camera.

### Steps
```bash
git clone <your-repo-url> scanwise
cd scanwise
flutter pub get          # also generates the translations (lib/l10n)
cp .env.example .env     # then add your Supabase keys and the AI server address (see below)
flutter run
```

### Setting up Supabase (accounts, cloud history, profile photos)
ScanWise uses [Supabase](https://supabase.com) for sign-up and login, the user profile, the scan history, favorites, chat messages and profile photos. It takes about 5 minutes.

1. **Create a project.** Sign in at https://supabase.com/dashboard, click **New project**, choose a name, a database password and a region close to you (for example *West EU*), then wait about 2 minutes.
2. **Create the tables.** In the dashboard, open **SQL Editor** → **New query**. Paste the whole content of [`supabase/schema.sql`](supabase/schema.sql) and click **Run**. This creates:
   - the tables `profiles`, `scans`, `favorites`, `chat_messages`, and (version 2) `meal_plans`, `weight_logs`, `food_logs`, plus the new profile columns (health conditions, allergies, Gym profile),
   - (part 8, AI server) the `sources` column and the general chat in `chat_messages`, and the `ai_feedback` table for the "Useful?" buttons,
   - **Row Level Security** policies, so each user can only read and write their own rows,
   - a **trigger** that creates the `profiles` row automatically when someone signs up,
   - the public **`avatars`** storage bucket and its policies.

   You can run the script again safely. It doesn't duplicate anything.

   > **Already ran it before?** Run the **whole file again**. The "VERSION 2" part adds the Gym / allergies columns and tables (until then, saving the profile fails and the app says "Saved on your phone…"). Part 8 adds the AI server changes (until then, chat messages and "Useful?" votes are not saved).
3. **Turn off email confirmation (for testing).** Go to **Authentication → Sign In / Providers → Email** and switch off **Confirm email**, then save. New accounts can then log in immediately. If you leave it on, the app shows "Confirm your email, then log in" after registering.
4. **Check the avatars bucket.** Go to **Storage**. You should see a bucket named `avatars` marked *Public*. If it is missing (some projects block SQL access to storage), click **New bucket**, name it `avatars`, switch on **Public bucket** and save, then run `schema.sql` again so the upload policies are created.
5. **Copy the keys.** Go to **Project Settings → API** (or click the **Connect** button). Copy the **Project URL** and the **anon public** key into `.env`:
   ```
   SUPABASE_URL=https://your-project-id.supabase.co
   SUPABASE_ANON_KEY=eyJhbGciOi...
   ```
   The anon key is meant to be inside the app. The data is protected by Row Level Security, not by hiding this key. **Never** put the `service_role` key in the app.
6. Do a **full restart** of the app (not a hot reload). Register a new account. It should appear under **Authentication → Users**, with its row in **Table Editor → profiles**.

> Create your test accounts **after** running `schema.sql`. An account created before that has no `profiles` row. The app adds the row the next time the profile is saved, but it's simpler to start clean.

#### How the cloud and offline modes work together
- **Scores are always computed on the phone** (`score_service.dart`). Supabase only stores the results.
- **Local first:** every scan or favorite is first saved in the local SQLite cache (sqflite) with `synced = 0`, then `StorageService.sync()` sends it to Supabase in the background. If the phone is offline, nothing is lost: the rows are sent at the next sync (app start, opening History or Favorites, or the next scan).
- **History when offline:** History and Favorites always read the local cache, so they work without internet.
- **New phone:** after logging in, the scans and favorites stored in Supabase are downloaded into the local cache.
- **Profile:** a copy is kept on the phone, so "Your score" still works offline.
- **Chat:** messages are saved in `chat_messages` with their sources when online, and reloaded next time you open the chat for that product, or the general chat (`barcode` = null).
- **Feedback:** a thumbs up / down under a sourced AI answer is saved in `ai_feedback` (own rows only).

### Connecting the ScanWise AI server
The AI (explanations, chat, alternatives, meal plans) comes from the team's own server, in the [`server/`](server/README.md) folder. There is no API key to buy and no external AI service.

1. Install and start the server on a PC by following [`server/README.md`](server/README.md) (Python, Ollama, then `python ingest.py` and `uvicorn app.main:app --host 0.0.0.0 --port 8000`).
2. Find the PC's address on the Wi-Fi with `ipconfig` (for example `192.168.1.20`). The phone must be on the same Wi-Fi.
3. Put the address in the app's `.env`:
   ```
   RAG_SERVER_URL=http://192.168.1.20:8000
   RAG_SERVER_KEY=          # only if the server sets RAG_SERVER_KEY
   ```
4. Do a full restart of the app (not a hot reload): `.env` is bundled as an asset.

`.env` is listed in `.gitignore`, so it is never committed. If `RAG_SERVER_URL` is empty, the server is off or you are offline, the app still works: scores and allergy alerts are computed on the phone, and the AI sections show "AI unavailable".

The app sends the server only your diseases, allergies, diets, language and the product, never your name, email or account id. Every AI answer shows its **sources** (document, organisation, date) and the "Not medical advice" note.

### iOS only
```bash
cd ios && pod install && cd ..
```
The minimum iOS version is **15.5**, because ML Kit requires it. This is already set in `ios/Podfile`.

---

## 2. Features and where they are

| Requirement | Where |
|---|---|
| Splash, Login, Register, Home (Scaffold with appBar, drawer, body) | `screens/splash_screen.dart`, `login_screen.dart`, `register_screen.dart`, `home_screen.dart` |
| Drawer with DrawerHeader, CircleAvatar, ListTiles and Divider | `widgets/app_drawer.dart` |
| Named routes (`Navigator.pushNamed`) | `routes.dart` |
| Form validation, prefixIcon, password toggle (suffixIcon), SnackBar, "Don't have an account?" | `login_screen.dart`, `register_screen.dart`, `widgets/password_field.dart` |
| Auth with Supabase: register, login, logout, forgot password | `services/auth_service.dart`, `widgets/forgot_password_dialog.dart` |
| Profile and avatar (Supabase table + Storage bucket) | `services/profile_service.dart`, `widgets/avatar_picker.dart` |
| Database schema, RLS and trigger | `supabase/schema.sql` |
| Barcode scan (mobile_scanner) with haptics | `screens/scanner_screen.dart` |
| Camera photo (image_picker) and on-device OCR (ML Kit) | `screens/ingredient_photo_screen.dart`, `services/ocr_service.dart` |
| Microphone (speech_to_text) | `screens/chat_screen.dart` |
| GPS (geolocator) and map (flutter_map with OpenStreetMap, no key) | `services/location_service.dart`, `screens/stores_map_screen.dart` |
| Gyroscope (sensors_plus) | `widgets/effects/gyro_tilt.dart` |
| AI server client (explanations, chat, alternatives, meal plans, with sources) | `services/ai_service.dart`, `widgets/sources_list.dart`, `server/` |
| History and favorites (sqflite cache, synced to Supabase) | `services/storage_service.dart`, `services/cloud_sync_service.dart` |
| Nutrition chat: about a product, or general questions from Home and the menu | `screens/chat_screen.dart`, `services/chat_history_service.dart` |
| Alternatives re-checked on the phone (allergies, profile conflicts) | `services/alternatives_check_service.dart`, `widgets/alternatives_section.dart` |
| "Useful?" feedback on AI answers (Supabase `ai_feedback`) | `widgets/feedback_buttons.dart`, `services/feedback_service.dart` |
| Health conditions: type 2 diabetes, hypertension, high cholesterol | `services/personal_score_service.dart` (one function per condition) |
| 14 allergens + custom allergies (red / amber banners, score 0) | `models/allergen.dart`, `widgets/allergy_banner.dart` |
| Food search: local table, then Open Food Facts | `services/food_search_service.dart`, `screens/food_search_screen.dart`, `assets/data/foods.json` |
| Needs & tracking: BMR, TDEE, macros, BMI, weight timeline | `services/nutrition_calc_service.dart`, `screens/gym_screen.dart` |
| AI meal plan (Moroccan foods, allergy-safe) + daily tracker + weight chart (fl_chart) | `screens/meal_plan_screen.dart`, `widgets/daily_tracker_card.dart`, `widgets/weight_progress_card.dart` |
| "Not medical advice" note + no diagnosis or medication advice from the AI | `widgets/medical_disclaimer.dart`, `server/app/guardrails.py` |
| FR / EN / AR with full RTL | `lib/l10n/*.arb` |

### Screens
Splash → Login → Register → Profile Setup → Home (bottom tabs: **Scan · Food · Needs & tracking**) → Scanner → Product → Chat (product or general) → Ingredient Photo → Food Search → Needs & tracking → Gym Profile → Meal Plan → History → Favorites → Stores Map → Settings

---

## 3. How the score works

All scoring runs **on the phone**, so it also works offline.

### Food (`lib/services/score_service.dart`)
```
score = 0.6 × nutrition + 0.3 × additives + 0.1 × organic
```
- **Nutrition (0–100)** comes from the Nutri-Score letter: A=100, B=80, C=55, D=30, E=10. When there is no letter, it is estimated from sugar, saturated fat, salt and calories, with small bonuses for fiber, protein and fruit/vegetables.
- **Additives (0–100)**: only the **worst** additive counts. No risk = 100, limited = 75, moderate = 40, high = 0. See the ceilings below.
- **Organic**: 100 if the product has an organic label, otherwise 0.
- **Ceilings** (the lowest one wins), so that clean additives can't hide bad nutrition: Nutri-Score C → 55 max, D → 35 max, E → 20 max; a high-risk additive → 49 max; no nutrition data at all → 49 max. Without a letter, the estimated nutrition points follow the same ceilings (≤ 55, ≤ 30, ≤ 10 points).

Example: Nutri-Score B, one "limited" additive, not organic gives 0.6×80 + 0.3×75 + 0 = **71 (Good)**. Nutri-Score D without additives gives 18 + 30 = 48, capped to **35 (Poor)**.

| Level | Range | Color |
|---|---|---|
| Excellent | 75–100 | `#2F6B3A` |
| Good | 50–74 | `#7A9A3A` |
| Poor | 25–49 | `#D08A2E` |
| Bad | 0–24 | `#B23A2E` |

### Personal score (`lib/services/personal_score_service.dart`)
| Profile | Rule |
|---|---|
| **Type 2 diabetes** | sugar ≥ 22.5 g = conflict · ≥ 10 g: −25 · ≥ 5 g: −10 |
| Gluten-free / lactose intolerant | gluten / milk present = conflict |
| Halal | pork, alcohol or gelatin = conflict (unless the product is labelled halal) |
| Vegetarian / vegan | meat, fish or gelatin = conflict (vegan also: milk, eggs, honey, carmine) |
| **Hypertension** | salt > 1.5 g = conflict · salt > 0.3 g: −10 · sodium additives (E250, E251, E621, E211, E339, E450, E452, E500…): −5. *Sources: WHO (< 5 g salt/day), UK FSA "high" and "low" salt label thresholds (1.5 and 0.3 g/100 g).* |
| **High cholesterol** | saturated fat > 5 g = conflict · > 1.5 g: −15 · hydrogenated oil (trans fat) = conflict. *Sources: WHO (< 10 % of energy from saturated fat; REPLACE programme to eliminate trans fat), UK FSA thresholds (5 and 1.5 g/100 g).* |

ScanWise covers exactly three diseases: type 2 diabetes, hypertension and high cholesterol. A **conflict** shows the red banner and caps "Your score" at 15. Ingredient keywords are checked in French, English and Arabic.

### Allergies
The 14 major allergens of EU Regulation 1169/2011 (also used in Morocco): gluten, crustaceans, eggs, fish, peanuts, soy, milk, tree nuts, celery, mustard, sesame, sulphites, lupin, molluscs. The user can also type their own ("kiwi, fraise"). All of them are stored in the `allergies text[]` column.

| Found in… | Result |
|---|---|
| `allergens_tags` (Open Food Facts), or a keyword in the ingredient list, or E220–E228 for sulphites | **Contains**: full-width **red** banner at the top of the product page, "Your score" = **0**, heavy haptic + shake |
| `traces_tags`, or a keyword **after** "peut contenir / may contain / قد يحتوي" | **May contain traces**: **amber** banner |

The ingredient text is cut at "peut contenir…", so a "may contain nuts" line is never mistaken for a real ingredient.

### Healthier alternatives
Real products from Open Food Facts (same category, better score) and the AI server's ideas. **Before showing them, the phone checks each one again** with the same rules as the scanner: anything that contains one of your allergens (or traces of it) or conflicts with your profile is hidden, and the page says how many were hidden. Product cards show your personal score.

### Needs & tracking calculator (`lib/services/nutrition_calc_service.dart`)
| Step | Formula |
|---|---|
| BMR (Mifflin-St Jeor) | 10 × kg + 6.25 × cm − 5 × age + 5 (men) / − 161 (women) |
| TDEE | BMR × 1.2 / 1.375 / 1.55 / 1.725 / 1.9 (5 activity levels) |
| Daily calories | gain: TDEE + 400 · lose: TDEE − 500 (never below 1 500 kcal for men / 1 200 kcal for women) · maintain: TDEE |
| Protein | 2.0 g/kg (lose) · 1.8 (gain) · 1.6 (maintain), inside the 1.6–2.2 g/kg range (ISSN) |
| Fat / carbs | fat = 25 % of the calories ÷ 9 · carbs = the rest ÷ 4 |
| BMI | kg ÷ m², WHO categories (18.5 / 25 / 30) |
| Timeline | lose 0.5 kg/week, gain 0.25 kg/week |

Example: man, 25 years, 180 cm, 80 kg, moderate activity, goal "lose" gives BMR 1 805, TDEE 2 798, **2 298 kcal/day** and 160 g of protein. Reaching 75 kg takes about 10 weeks.

### Food search
"2 eggs", "150 g riz", "٢٠٠ غ أرز" or a spoken sentence: the app splits the food name from the quantity, then looks in:
1. `assets/data/foods.json`: **151 common foods** (CIQUAL / USDA values per 100 g) including Moroccan dishes (harira, msemen, baghrir, tajines, couscous, pastilla, bissara, amlou, raib, chebakia…), with names in FR/EN/AR, darija spellings and the weight of 1 piece (egg = 50 g),
2. Open Food Facts text search.

If neither knows the food, the app says so: the AI never invents nutrition values.

The numbers update live with the quantity slider. The same allergy and health rules as the scanner run on the food, and "Add to today" saves it in `food_logs`. The Gym screen compares the day's total with your targets.

### Meal plans
The AI server builds breakfast, lunch, snack and dinner to match your targets, from its knowledge base, respecting your allergies, diseases and diets and preferring local foods. The plan shows its sources. **Safety net:** the app checks the foods of every plan against your allergies itself, regenerates up to 2 times if needed, and shows a red banner if an allergen is still there. Plans can be regenerated and saved (`meal_plans`).

### Safety
- A **"Not medical advice — consult a doctor"** note appears under health warnings, the calculator and meal plans.
- The AI server refuses diagnosis, medication, dose and out-of-scope questions with coded rules and sends the user to a doctor. An answer without a cited source is never shown.

### Local data
- `assets/data/additives.json`: about 90 E-numbers, each with a risk level and a short explanation in EN/FR/AR.

Unit tests (`flutter test`, 71 tests): score formula, the three diseases and allergies, food search, calculator, meal plans, Supabase mappings, the AI server client (offline, privacy, sources), the alternatives check and feedback. The AI server has its own tests (`server/`, `pytest`).

---

## 4. AI and offline behavior

| Situation | What happens |
|---|---|
| AI server reachable | The score is computed locally, then the server adds an explanation, healthier ideas and the chat, each with its sources and a "Useful?" thumbs up / down. |
| No server address, server off, or offline | The local score and alerts are shown, and the AI sections say "AI unavailable". |
| Offline, product scanned before | The product is loaded from the SQLite cache and marked "Offline: saved copy". |
| Offline scans and favorites | Saved in the local cache, then sent to Supabase when the phone is back online. |
| Barcode not found | You are offered "Photograph the ingredients": OCR, then an **Estimated** score computed on the phone from the E-numbers and your profile; the AI server explains it when reachable. |

The server always answers JSON with `status`, `text` and `sources` (see [`server/README.md`](server/README.md)). If it is slower than 45 s (explanations) or 60 s (chat, meal plans), the app shows "AI unavailable".

## 5. Data sources (free, no key)
- Food: Open Food Facts, `world.openfoodfacts.org/api/v2/product/{barcode}.json`
- Alternatives: the Open Food Facts search API, same category, products sold in Morocco first
- Stores: OpenStreetMap through the Overpass API. Marjane, Carrefour, BIM and Aswak Assalam are highlighted.
- Map tiles: OpenStreetMap

---

## 6. 3D and motion effects (pure Flutter)

Each effect lives in `lib/widgets/effects/` with comments that explain the math. All of them turn off when **Settings → Reduce motion** is enabled, or when the phone's own "remove animations" accessibility setting is on.

| Effect | File |
|---|---|
| Home hero: card stack tilting with the gyroscope, with parallax layers | `tilt_card_stack.dart`, `gyro_tilt.dart` |
| Scan button with a physical press and spring release | `press_3d_button.dart` |
| Scanner laser and corner brackets that snap onto the barcode | `scanner_overlay.dart` |
| "Analyzing…" to score card flip (rotateY) | `flip_reveal.dart` |
| Shake for Bad products | `shake.dart` |
| Layered 3D gauge with spring fill and count-up | `score_gauge.dart` |
| Alternatives carousel with perspective | `carousel_3d.dart` |
| Depth-stacked history | `depth_stack_list.dart` |
| Swipe to delete with spring physics | `swipe_to_delete.dart` |
| Perspective page transition | `perspective_route.dart` |

The product photo uses a `Hero` animation from the lists to the product screen, and it tilts with the gyroscope.

---

## 7. Project structure
```
lib/
  main.dart            app start, theme, language
  routes.dart          named routes
  theme.dart           colors, fonts, light and dark themes
  l10n/                ARB translations (en, fr, ar) and enum labels
  models/              product, nutriments, user_profile, additive, score…
  services/            supabase, auth, profile, storage (local cache),
                       cloud_sync, chat_history, food_api, score,
                       personal_score, ai, ocr, location, settings, additive,
                       food_search, nutrition_calc, gym, feedback,
                       alternatives_check
  screens/             one file per screen
  widgets/             reusable UI pieces
  widgets/effects/     3D and motion effects
assets/data/           additives.json, foods.json
supabase/schema.sql    tables, RLS policies, trigger, avatars bucket
server/                ScanWise AI server (FastAPI, ChromaDB, Ollama), see server/README.md
```

## 8. Troubleshooting
- **"Supabase is not configured".** `SUPABASE_URL` or `SUPABASE_ANON_KEY` is empty in `.env`. Fill them in, then do a full restart.
- **"Please confirm your email first".** Email confirmation is still on. Turn it off (Setup, step 3) or click the link in the email.
- **Login works but History stays empty on a second phone, or the drawer photo doesn't upload.** `schema.sql` wasn't run, or it failed partway. Run it again, and check **Table Editor** and **Storage → avatars**.
- **"Too many attempts".** Supabase limits how many auth emails can be sent each hour on the free plan. Wait a little, or turn off email confirmation for testing.
- **Fonts look plain the first time.** `google_fonts` downloads the fonts on first launch, so connect to the internet once.
- **No supermarkets on the map.** The public OpenStreetMap servers are sometimes overloaded. The app tries Overpass, then Nominatim + Photon. If all of them fail it says so, so tap **Retry** a minute later.
- **"AI unavailable" even when online.** Check `RAG_SERVER_URL` in `.env` (the PC's Wi-Fi address, not `localhost`), then do a full restart. Open `http://<address>:8000/health` in the phone's browser: if it doesn't load, the server is off, the phone is on another network, or the Windows firewall blocks Python. If `"llm": false`, start Ollama on the PC.
- **The AI says it found no reliable information.** The knowledge base has no passage on that topic: add a document in `server/knowledge/` and run `python ingest.py`.
- **No tilt effect.** The device has no gyroscope (an emulator, for example), or Reduce motion is on.
- **Voice input does nothing on Android.** Make sure Google's speech services app is installed and enabled.
