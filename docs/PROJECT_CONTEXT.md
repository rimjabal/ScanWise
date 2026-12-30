# ScanWise: full project context (for an AI assistant)

You are joining an existing Flutter project called **ScanWise**. Read this whole document before changing anything. It describes the goal, constraints, architecture, every important file, the data model, the business rules and the known pitfalls. When this document and the code disagree, **the code wins**: read the file first.

---

## 1. What the app is

- A **mobile app (Android + iOS) for people with type 2 diabetes, hypertension or high cholesterol** — exactly these three diseases, per the cahier des charges (`docs/Cahier_De_Charge_ScanWise.pdf`). You scan a **food** barcode and get a **health score from 0 to 100**, a personal score, allergy alerts, an explanation with cited sources, and healthier alternatives.
- Two parts: this **Flutter app** (scores and alerts computed on the phone) and the **ScanWise AI server** in `server/` (FastAPI + ChromaDB + Ollama, RAG over a validated knowledge base, always cites sources). No external AI service.
- **University project** by **Rim Jabal and Yassine Jaabouk** (Morocco). The credit "Made by Rim Jabal & Yassine Jaabouk" is at the bottom of the Drawer and in the README.
- **Moroccan focus:** UI in **French (default), English and Arabic (full RTL)**. Prefers local products and foods, and nearby stores (Marjane, Carrefour, BIM, Aswak Assalam).
- Dart package name: `scanwise`. Android applicationId: `com.scanwise.scanwise`.
- Toolchain used: Flutter 3.50.3 on Windows; Python 3.12+ and Ollama for the server. There is no Mac, so iOS is configured but has never been built.
- The 14 use cases of the cahier: S'inscrire, S'authentifier, Gérer son profil et ses préférences, Scanner un produit, Analyser une photo d'ingrédients, Consulter l'explication et les alternatives, Rechercher un aliment, Consulter l'historique et les favoris, Poser une question nutritionnelle, Générer un plan de repas, Calculer ses besoins caloriques, Suivre son alimentation et son poids, Localiser les magasins proches, Mettre à jour la base de connaissances (server: `python ingest.py`).

## 2. Hard rules (from the owner; keep them)

1. **Code must stay simple, readable, well commented and beginner-friendly.** No over-engineering.
2. **State management is `setState` plus simple singleton or static services.** No Bloc, Riverpod or Provider.
3. **One widget per file, short files.** Comments explain *why* and the math behind effects.
4. **Every user-facing string goes in the ARB files in FR, EN and AR.** Never hard-code UI text (exception: brand names, units).
5. **Design system is editorial "modern food magazine".** Don't change it:
   - Palette: background `#F6F4EF`, ink `#141414`, surface `#ECE9E1`, divider `#D9D5CB`. Dark mode is high contrast: `#0E0E0E` background, `#F2F2F2` text.
   - Score colors: excellent `#2F6B3A`, good `#7A9A3A`, poor `#D08A2E`, bad `#B23A2E`. Macro colors: protein `#2F6B3A`, carbs `#C79A2B`, fat `#9C5536`. **Solid colors only.**
   - Fonts (google_fonts): **Fraunces** for headings, **IBM Plex Sans** for body, **IBM Plex Mono** for numbers and scores, **Noto Naskh Arabic** for all text in Arabic.
   - Layout: 8px radius, flat cards (background shift, no colored borders), 1px dividers, large mono numbers, asymmetric layouts. Icons: Material `Icons.*_outlined`, used sparingly.
   - **Forbidden:** purple/blue gradients, any gradient or gradient text, emojis in headings, the Inter font, colored-border cards, glassmorphism/blur, low-contrast dark mode, rows of 3 icon boxes, badges above headlines, Lucide icons, the default untouched Material look, fade-in on scroll, cursor/glow effects.
6. **3D and motion effects are pure Flutter** (Matrix4, CustomPainter, physics simulations) at 60 fps. **Every effect must respect "Reduce motion"** through `Motion.isReduced(context)`.
7. **Scores and allergy alerts are always computed on the phone** (`score_service.dart`), also for the "Estimated" photo mode. The AI only explains; it never decides a score. **Do not change the scoring formula** without the owner's request (last change: stricter rules, 24 December 2026, asked by the supervisor).
8. **Safety:** health warnings, the calculator, meal plans and every AI answer show `MedicalDisclaimer` ("Not medical advice — consult a doctor"). The server refuses diagnosis, medication, dose and out-of-scope questions with coded rules (`server/app/guardrails.py`) and never shows an answer without a source. Nobody on the team writes medical content: the knowledge base holds only validated documents.
9. After every change: `dart format lib test`, **`flutter analyze`** and **`flutter test`** (100 tests, all passing), plus `pytest` in `server/` (201 tests) when the server changes. Analyze currently reports ~68 infos that are all the Flutter 3.50 `material.dart` deprecation (and the missing `.env` asset when there is no `.env`); fixing them is a separate migration.
10. Secrets live only in `.env` (git-ignored). Never print, log or commit keys.

## 3. Tech stack (pubspec dependencies)

`supabase_flutter` (auth, Postgres, storage) · `sqflite` + `path` (offline cache) · `shared_preferences` (settings, profile cache) · `http` (Open Food Facts, the AI server, OSM) · `flutter_dotenv` (.env) · `mobile_scanner` (barcodes) · `image_picker` · `google_mlkit_text_recognition` (on-device OCR, Latin script) · `speech_to_text` · `geolocator` · `flutter_map` + `latlong2` (OpenStreetMap tiles, no key) · `sensors_plus` (gyroscope) · `fl_chart` (weight chart) · `google_fonts` · `intl` · `flutter_localizations` (SDK).
`crypto` was **removed** when auth moved to Supabase.

## 4. Configuration and secrets

`.env` (bundled as a Flutter asset, so a **full rebuild is needed after editing it**; a template is in `.env.example`):
```
RAG_SERVER_URL=http://192.168.x.x:8000   # the PC running server/, same Wi-Fi as the phone
RAG_SERVER_KEY=                          # optional shared key, same value as the server's
SUPABASE_URL=https://<project>.supabase.co
SUPABASE_ANON_KEY=...
```
- `main.dart` order: `dotenv.load(isOptional: true)`, then `SupabaseService.init()`, then `SettingsService.load()`, then `runApp`.
- Supabase is initialized with `Supabase.initialize(url:, publishableKey: <anon key>)`. `anonKey` is deprecated in supabase_flutter 2.18.
- Gemini was **removed** (cahier: no external AI). The AI server has its own `server/.env` (Ollama URL, `qwen2.5:7b-instruct`, `bge-m3`, thresholds); see `server/README.md`.
- Android allows cleartext HTTP (`usesCleartextTraffic`) and iOS allows local networking, so the phone can reach the server on the LAN. Use HTTPS for a real deployment.

## 5. Folder structure

```
lib/
  main.dart              app start, MaterialApp, themes, locales (ListenableBuilder on settings)
  routes.dart            AppRoutes constants + onGenerateRoute (every route uses PerspectivePageRoute)
  theme.dart             AppColors (score/risk/macro colors), AppTheme.light/dark/mono()
  l10n/                  app_en.arb (template), app_fr.arb, app_ar.arb, generated app_localizations*.dart,
                         l10n_helpers.dart (labels for enums: levels, diets, risks, notes, allergens, auth errors)
  models/                product, nutriments, score_level, score_result, additive, allergen, user_profile,
                         gym_profile, food_item, meal_plan, gym_logs, ai_results
  services/              see section 7
  screens/               one file per screen (section 6)
  widgets/               reusable UI pieces
  widgets/effects/       3D and motion effects (section 10)
assets/data/             additives.json (88 E-numbers, EN/FR/AR),
                         foods.json (151 foods per 100 g, EN/FR/AR names + darija aliases + unit grams + allergens)
supabase/schema.sql      the whole DB: tables, RLS, trigger, storage bucket, "VERSION 2" section (re-runnable)
test/                    score_service, health_rules, food_search, nutrition_calc, meal_plan, supabase_mapping,
                         ai_service (fake server), alternatives_check (+ feedback row)
server/                  AI server: app/ (config, schemas, ollama_client, knowledge_base, guardrails,
                         prompts, pipeline, main, menu = meal plan where the model
                         picks foods and the code sets the grams, foods = food table, notes, portions,
                         swaps = what can replace a product), ingest.py, knowledge/ (validated documents), tests/
android/app/proguard-rules.pro   -dontwarn for ML Kit chinese/devanagari/japanese/korean (R8 release fix)
ios/Podfile              platform :ios, '15.5' (ML Kit minimum)
README.md                presentation of the project (French)
docs/guide-technique.md  setup (Supabase, AI server address), formulas, rules, troubleshooting
docs/conception/         OLD UML diagrams: not a reference, do not edit
```

## 6. Screens and navigation

Named routes in `AppRoutes`: `/` splash, `/login`, `/register`, `/profile-setup` (argument `true` = editing), `/home`, `/settings`, `/scanner`, `/product` (argument: barcode `String`), `/chat` (argument: `Product`, or nothing for the general chat), `/ingredient-photo`, `/history`, `/favorites`, `/stores-map`, `/food-search`, `/gym`, `/gym-profile`, `/meal-plan`.

- **Splash:** loads AdditiveService, then goes to Home if there is a Supabase session (it also loads the profile and runs `sync()` in the background), otherwise to Login.
- **Login:** form validation, PasswordField with a show/hide toggle, Supabase errors shown in a translated SnackBar, a "Forgot password?" dialog (`resetPasswordForEmail`), and a "Don't have an account?" TextButton.
- **Register:** goes to Profile Setup. If "Confirm email" is enabled in Supabase, it shows a SnackBar and pops back to Login.
- **Profile Setup:** three groups: health conditions (type 2 diabetes, hypertension, high cholesterol), diets (vegetarian, vegan, halal, gluten-free, lactose intolerant), and allergies (14 checkboxes plus a free-text "other", comma separated). An old `nut_allergy = true` row is read as the peanuts + tree nuts allergens.
- **Home:** Scaffold with an AppBar, the Drawer (`app_drawer.dart`, DrawerHeader with `AvatarPicker`, ListTiles incl. "Ask a nutrition question", Divider, credit) and a **NavigationBar with 3 tabs: Scan · Food · Needs & tracking** (the `gym` label; code and routes keep the name "gym"). The Scan tab has the greeting, the `TiltCardStack` 3D hero, the `Press3DButton` Scan button, links to manual barcode entry and ingredient photo, the "Ask a nutrition question" button, and recent scans. The Food and Gym tabs embed `FoodSearchScreen(embedded: true)` and `GymScreen(embedded: true)`, which then render without their own Scaffold.
- **Scanner:** mobile_scanner (EAN-13/8, UPC-A/E) with `ScannerOverlay` (laser line plus brackets that snap onto the barcode corners, mapped from image coordinates to screen coordinates with BoxFit.cover math), haptics on detection, a torch toggle, manual entry, and an error builder.
- **Product (the hero screen):**
  - The full-width **allergy banner** (red = contains, amber = traces) sits above the scrolling content.
  - `ProductHeader`: a tilting `ProductPhotoCard` with a Hero animation, brand, name, category, barcode.
  - `FlipReveal` from `AnalyzingCard` to `ScoreCard`: `ScoreGauge`, the serif verdict, and the "General vs Your score" pair.
  - Bad score or an allergen triggers `Shake` plus a heavy haptic; Excellent triggers a light haptic.
  - Then, in order: conflict banner, `MedicalDisclaimer`, `ScoreBreakdown` (formula rows plus personal adjustments), `AiInsightCard` (server explanation + `SourcesList` + `FeedbackButtons`), `NutritionSection`, `AdditivesSection`, `AlternativesSection` (Open Food Facts carousel plus AI ideas, both re-checked by `AlternativesCheckService`, plus a "where to buy" link).
  - Bottom: "Ask about this product" goes to Chat. AppBar: favorite heart.
- **Chat:** AI server chat, either about a product (from the product page) or general (from Home / Drawer, `product == null`, BF13). You type or use the mic (on-device recognition). Suggested question chips. Answers show their sources and "Useful?" buttons. Messages (with sources) are saved in Supabase `chat_messages` (`barcode` null for the general chat) and reloaded.
- **Ingredient Photo:** image_picker, then ML Kit OCR into an editable text field, then the **local** estimate (`ScoreService.estimateFromText`), shown as an "Estimated" score; the server explains it (`analyzeIngredients`) with sources. Saved as a scan with `source = 'photo'` and the local scores.
- **History:** `DepthStackList` plus `SwipeToDelete` cards. Reads the cache and syncs. Photo scans can't be reopened.
- **Favorites:** plain list with swipe to delete.
- **Stores Map:** flutter_map with OSM tiles, a GPS marker and store pins (green for the Moroccan chains), and a list sorted chains first, then by distance. The error state has a Retry button.
- **Settings:** language FR/EN/AR (also saved to the profile), theme system/light/dark, Reduce motion, Edit profile.
- **Food Search:** text or mic, then results with a quantity slider, live kcal and macros, warnings, and "Add to today".
- **Gym:** setup prompt, or `GymTargetsCard` (big kcal number, `MacroRing`, BMI, BMR and TDEE), then `WeightTimeline`, `DailyTrackerCard`, the meal plan button, `WeightProgressCard` (fl_chart), Edit Gym profile, and disclaimers.
- **Gym Profile:** age, sex (SegmentedButton), height, weight, optional target weight, goal (lose, maintain, gain), activity level 1–5 (RadioGroup).
- **Meal Plan:** an AI server 1-day plan (with sources; a refusal shows the server's message and disables Save) (breakfast, lunch, snack, dinner) with Regenerate and Save, plus the list of saved plans.

## 7. Services (lib/services)

| File | Responsibility |
|---|---|
| `supabase_service.dart` | `init()` from .env, `isConfigured`, `client`, `userId`. |
| `auth_service.dart` | Singleton. `register`, `login`, `resetPassword`, `logout`, `hasSession`. Methods return `AuthError?` (null = OK). Maps Supabase error codes (`invalid_credentials`, `user_already_exists`/`email_exists`, `email_not_confirmed`, `weak_password`, rate limits, network) to the enum; `confirmEmailSent` when signUp returns no session; an empty-identities signUp means emailTaken. `_afterLogin` loads the profile, applies the profile language and runs sync. |
| `profile_service.dart` | Singleton. `current` (UserProfile). `load()` from `profiles`, falling back to the shared_preferences cache (`profile_cache`) offline. `save()` uses **upsert**, so it also works when the trigger never created a row, and returns false when offline (the change is still cached). `saveLanguage`. `uploadAvatar(File)` puts the file in bucket `avatars` at `<uid>/avatar.jpg` with upsert, then saves the public URL plus `?v=timestamp` as a cache-buster. `clear()`. |
| `storage_service.dart` | **Local-first sqflite cache** (`scanwise.db`, version 2; the v1 tables are dropped on upgrade). Tables `scans` (local_id autoincrement, user_id, remote_id, barcode nullable, product_name, brand, image_url, category, general_score, personal_score, source, product_json, created_at ms, synced, deleted) and `favorites` (PK user_id+barcode, …, synced, deleted). API: `addScan`, `addPhotoScan`, `getHistory({refresh})` (one card per barcode, the latest), `deleteScan`, `clearHistory`, `getCachedProduct`, `getFavorites`, `isFavorite`, `toggleFavorite`, `removeFavorite`, `sync()`. Deletes are soft (`deleted = 1`) until the sync completes. `SavedProduct` class (with `isPhoto`, `localId`, `key`). |
| `cloud_sync_service.dart` | `sync(db, uid)` with a `_running` guard. Order: push pending scans (insert, store the returned id in `remote_id`), apply deleted scans (delete by remote id), push favorites (upsert onConflict `user_id,barcode`), apply deleted favorites, pull remote scans not yet known (limit 200), pull favorites (insert ignore). Any error stops the sync silently; it retries next time. |
| `chat_history_service.dart` | `load(barcode?)` / `save(barcode?, msg)` on `chat_messages` (null barcode = general chat, sources saved), online only, errors ignored. |
| `alternatives_check_service.dart` | BF16: `isSafeProduct` / `isSafeIdea` / `safeProducts` / `safeIdeas`. Hides any alternative with an allergen (contains or traces) or a profile conflict, using `ScoreService`. AI ideas are checked on name + explanation. |
| `feedback_service.dart` | BF18: `send(kind, helpful, answer, question?, sources)` inserts into `ai_feedback`; `row(...)` builds the row (answer cut at 2000 chars). |
| `gym_service.dart` | Online only, throws when offline. `addFood(food, name, grams)`, `todayFoods()` (since local midnight), `deleteFood`, `logWeight(kg)` (upsert on `user_id,logged_on`, also updates the profile weight), `weights()`, `saveMealPlan`, `savedMealPlans`, `deleteMealPlan`. |
| `food_api_service.dart` | Open Food Facts v2 product only (`fields=` list includes traces_tags), with User-Agent `ScanWise/1.0 (university lab project)`. Returns null when not found and throws when offline. `searchAlternatives`: v2 search on `mainCategory`, Morocco first then world, keeps products with a better local score, at most 8. |
| `nutri_score_service.dart` | Computes the Nutri-Score letter from the label when Open Food Facts has none. |
| `score_service.dart` | The food formula (section 8) and `estimateFromText` for OCR. |
| `personal_score_service.dart` | "Your score": **one function per condition**, each with its threshold and source in comments, plus `checkAllergies` (section 8). Private helpers `_Facts`, `_Notes`, `_containsWord` (Unicode-aware whole word match, `(?<!\p{L})word(?!\p{L})`, because `\b` is ASCII-only), `_hasAdditive` (`e500` also matches `en:e500ii`). |
| `additive_service.dart` | Loads additives.json. `lookup(tag)` (handles `en:` prefixes and letter suffixes), `findENumbers(text)`. |
| `ai_service.dart` | Client of the AI server (`RAG_SERVER_URL`, optional `X-API-Key`). `analyzeProduct` (/explain + /alternatives in parallel, 45 s) → `ProductInsight` with sources, `chat(product?, score?, profile, history, question)` (/chat, 60 s) → `ChatReply`, `analyzeIngredients` (/explain) → `IngredientAnalysis` (no score), `generateMealPlan` (/meal-plan, 60 s) → `MealPlan` (empty meals + `notice` when refused), `estimateFood` → always null. Sends only diseases, diets, allergies, language and the product (`profileJson` / `productJson`), never name, email or id. Any failure returns null → "AI unavailable". `client` and `timeoutOverride` are replaceable in tests. |
| `ocr_service.dart` | ML Kit TextRecognizer, Latin script; always closes the recognizer. |
| `location_service.dart` | `getPosition()` (permissions, null on failure; the default center is Casablanca 33.5731,-7.5898). `nearbyStores(me)`: **Overpass** (12 s timeout) first; on failure **Nominatim** ("supermarket", bounded 6 km viewbox) **plus Photon** (one query per chain) in parallel; merged and de-duplicated (same name within 50 m), places beyond 7 km dropped; throws only when every source fails. `_chainOf` normalizes the Turkish "İ" so "BİM" counts as BIM. |
| `food_search_service.dart` | `parseQuery` ("2 eggs" = count, "150g riz" or "riz 150 g" = grams, Arabic-Indic digits, kg). `searchLocal` (normalize accents and Arabic, scoring exact/startsWith/word/contains, strips plural s/x, top 6). `search` tries local, then OFF `cgi/search.pl`; the AI never invents nutrition values. |
| `nutrition_calc_service.dart` | Pure Gym formulas (section 9). |
| `settings_service.dart` | ValueNotifiers `locale` (default fr), `themeMode`, `reduceMotion`, persisted with shared_preferences. |

## 8. Scoring rules (core business logic)

**Food score** (`score_service.dart`): `score = 0.6 × nutrition + 0.3 × additives + 0.1 × organic`.
- Nutrition comes from the Nutri-Score letter: A=100, B=80, C=55, D=30, E=10. Without a letter the app computes it from the label with the official 2023 method (`nutri_score_service.dart`: foods, drinks, fats; never better than C when energy, sugars, saturated fat or salt is missing). With no data at all it is 50.
- Additives: the **worst** additive decides: none 100, limited 75, moderate 40, high 0. **Ceilings, the lowest wins:** Nutri-Score C 55, D 35, E 20 (same for a letter computed by the app); high-risk additive 49; no nutrition data 49 (`ScoreCap`).
- Organic: 100 if a label contains organic, biologique or `fr:bio`.
- Levels (`ScoreLevel`): Excellent 75–100, Good 50–74, Poor 25–49, Bad 0–24.
- Example: Nutri-Score B with one limited additive gives 71.

**Personal score** (`personal_score_service.dart`). Note kinds: **conflict** (red banner, Your score capped at **15**) and **adjustment** (± points). Values are per 100 g.
- Type 2 diabetes: sugar ≥22.5 = conflict · ≥10 −25 · ≥5 −10.
- Gluten-free, lactose intolerant: matching allergen = conflict.
- Halal (unless labelled `en:halal`): pork, alcohol, gelatin or E441 = conflict.
- Vegetarian: meat or fish (or `en:non-vegetarian`), gelatin = conflict. Vegan adds milk, eggs, honey, E120, E904 = conflict.
- **Hypertension:** salt >1.5 g = conflict · >0.3 g −10 · sodium additives (E250, E251, E621, E211, E331, E339, E450, E452, E500) −5.
- **High cholesterol:** saturated fat >5 g = conflict · >1.5 g −15 · hydrogenated oil (trans fat) = conflict.
- Keyword lists are in FR, EN and AR.

**Allergies** (`checkAllergies`): the 14 EU allergens (`models/allergen.dart`, with Open Food Facts tag and FR/EN/AR keywords) plus custom free-text ones. The ingredient text is **cut at "peut contenir / may contain / قد يحتوي"**:
- In `allergens_tags`, or a keyword before the cut, or E220–E228 for sulphites: **contains**. Your score is forced to **0**, with the red full-width banner, heavy haptic and shake.
- In `traces_tags`, or a keyword after the cut: **traces**, amber banner.
- Results are in `ScoreResult.allergyContains` / `allergyTraces` (Allergen names, or the custom strings).

`ScoreResult` fields: general, personal, nutritionPart, additivesPart, organic, cap, capValue, estimated, additives, notes, allergyContains, allergyTraces, plus getters conflicts, hasConflict and adjustments.

## 9. Gym formulas (`nutrition_calc_service.dart`, tested)

- BMR (Mifflin-St Jeor) = 10·kg + 6.25·cm − 5·age + 5 for men, −161 for women.
- TDEE = BMR × [1.2, 1.375, 1.55, 1.725, 1.9] for activity levels 1–5.
- Calories: gain = TDEE + 400; lose = TDEE − 500, never below 1500 kcal (men) or 1200 kcal (women); maintain = TDEE.
- Protein g/kg: lose 2.0, gain 1.8, maintain 1.6. Fat = 25 % of kcal ÷ 9. Carbs = the rest ÷ 4 (minimum 0).
- BMI = kg ÷ m², WHO categories at 18.5, 25 and 30.
- Timeline: lose 0.5 kg/week, gain 0.25 kg/week; weeks = ceil(|current − target| ÷ rate).
- Example: man, 25 years, 180 cm, 80 kg, level 3, lose gives BMR 1805, TDEE 2797.75, 2297.75 kcal and 160 g of protein; reaching 75 kg takes 10 weeks.
- The meal plan safety net: the app re-checks the plan's foods with `checkAllergies` and regenerates up to 2 more times; if an allergen remains, it shows the red banner.

## 10. Effects (lib/widgets/effects, all respect `Motion.isReduced`)

| File | What it does |
|---|---|
| `motion.dart` | `Motion.isReduced(context)`: the phone's disableAnimations setting OR the app's own Reduce motion setting. |
| `perspective_route.dart` | Page transition: setEntry(3,2,0.001), rotateY 0.31 rad plus 25 % slide (mirrored in RTL); the old page scales back. |
| `gyro_tilt.dart` | Integrates gyroscope rate × 0.02, damping 0.95, clamped to ±maxTilt; ValueNotifier builder. |
| `tilt_card_stack.dart` | Home hero: 3 cards plus parallax layers ("100" moves ×10, grid lines ×22, cards ×44 × closeness). |
| `press_3d_button.dart` | Scan button: sinks onto a colored base, tilts toward the finger, SpringSimulation back (stiffness 500, damping 14). |
| `scanner_overlay.dart` | Dim mask (evenOdd), corner brackets that snap with Rect.lerp and easeOutBack, red laser, green when locked. |
| `flip_reveal.dart` | rotateY 0→π, the back face is un-mirrored, `onFlipped` callback. |
| `shake.dart` | Horizontal shake: sin(t·4 turns)·12·(1−t). |
| `score_gauge.dart` | CustomPainter 270° arc in layers (side shadow, track, color, reflection), ticks at 25/50/75, spring fill, count-up number. |
| `macro_ring.dart` | Same 3D layering for the protein/carbs/fat share of kcal, with a spring fill. |
| `carousel_3d.dart` | PageView at 0.64 viewport; rotateY(−delta·0.5), scale 1−|delta|·0.12, RTL aware. |
| `depth_stack_list.dart` | Fixed itemExtent; cards leaving the top stay pinned, rotateX 0.4 and scale 0.9. |
| `swipe_to_delete.dart` | Drag, then spring off (more than 40 % of the width or velocity above 900) or a bouncy spring back; red layer hidden at rest. |

## 11. Supabase backend (`supabase/schema.sql`, re-runnable)

- **profiles:** id = auth.users.id, full_name, avatar_url, language (fr/en/ar), booleans (diabetic, vegetarian, vegan, halal, gluten_free, lactose_intolerant, hypertension, high_cholesterol; the old nut_allergy, pregnant, athlete, weight_loss, thyroid columns still exist in the DB but the app ignores them and writes nut_allergy = false), allergies text[], age, sex, height_cm, weight_kg, target_weight_kg, activity_level 1–5, goal (gain/lose/maintain), created_at.
- **scans:** id, user_id, barcode (null for photos), product_name, brand, image_url, category, general_score, personal_score, source ('barcode'|'photo'), created_at.
- **favorites:** …, score, unique(user_id, barcode).
- **chat_messages:** barcode (null = general chat), role ('user'|'assistant'), content, sources jsonb.
- **ai_feedback:** kind ('product'|'chat'|'photo'|'meal_plan'), helpful, question, answer, sources jsonb. RLS: insert and select own rows only.
- **meal_plans:** title, kcal, plan jsonb (meals + sources).
- **weight_logs:** weight_kg, logged_on date, unique(user_id, logged_on).
- **food_logs:** food_name, grams, kcal, protein, carbs, fat, source ('local'|'openfoodfacts'|'ai').
- **RLS on every table:** a user can only access rows where `(select auth.uid()) = user_id` (or `= id` for profiles).
- **Trigger** `on_auth_user_created` runs `handle_new_user()` (security definer, `search_path = ''`), which inserts a profile from `raw_user_meta_data` (`full_name`, `language`).
- **Storage:** public bucket `avatars`. Everyone can read; insert, update and delete are allowed only when the folder name equals the user's uid.
- The owner's project already has the v1 schema applied and "Confirm email" turned off. **Check with the user whether the VERSION 2 section and part 8 (AI server) have been run.** Without VERSION 2, profile saves fail and the app says "Saved on your phone…"; without part 8, chat messages and feedback are not saved.
- `UserProfile.toRow()` writes every diet column, `allergies` (allergen names plus custom strings in one array) and the gym columns if set. `fromRow` reads them back, with `GymProfile.fromRow` returning null if age, height or weight is missing.

## 12. Internationalisation

- `l10n.yaml`: arb-dir `lib/l10n`, template `app_en.arb`, `nullable-getter: false`. Generated output goes into `lib/l10n/`. `generate: true` is set in pubspec.
- Add new strings to all 3 ARB files (EN with `@key` placeholders, typed String), then run `flutter gen-l10n`.
- Enum labels live in `l10n_helpers.dart`: levelLabel, dietLabel, dietHint, riskLabel, noteLabel, allergenLabel, authErrorLabel.
- In Arabic the whole theme switches to Noto Naskh Arabic. Use `AlignmentDirectional` and `EdgeInsetsDirectional`-friendly layouts.

## 13. Platform configuration

- **Android manifest:** INTERNET, CAMERA, RECORD_AUDIO, FINE/COARSE_LOCATION, VIBRATE; camera and gyroscope features `required=false`; a `<queries>` entry for `android.speech.RecognitionService`; label "ScanWise"; `usesCleartextTraffic="true"` (LAN AI server).
- **Release build:** `build.gradle.kts` adds `proguardFiles(..., "proguard-rules.pro")`. Without it, R8 fails on the missing ML Kit language classes.
- **iOS:** Info.plist has the camera, photo library, microphone, speech recognition, location-when-in-use, motion and local network usage strings, and `NSAllowsLocalNetworking`; minimum target 15.5.
- **Build:** `flutter build apk --release` (about 103 MB; use `--split-per-abi` for about 35 MB). The owner installs the APK by hand. No emulator is available on the dev PC, so nothing can be checked visually from there.

## 14. Tests (`flutter test`, 100 passing; `server/`: `pytest`, 201 passing; real-model questions: `server/eval/`)

- `score_service_test`: formula, cap at 49, organic, halal/vinaigre, diabetic, Arabic pork, E-numbers, "three diseases only" scope.
- `health_rules_test`: hypertension, cholesterol, allergies (contains, traces split, OFF tags, sulphites via E223, Arabic and custom keywords).
- `food_search_test`: parsing, foods.json validity, "eggs/oeufs/بيض", darija names, scaling, egg allergy.
- `nutrition_calc_test`: BMR, TDEE, goals, floor, macros, BMI, timeline, compute().
- `meal_plan_test`: JSON parsing and the allergy safety net.
- `supabase_mapping_test`: profile row and JSON mapping (incl. nut_allergy migration), auth error mapping.
- `ai_service_test`: fake server (MockClient): offline / timeout / 503 → null while scores still work, no name/email/id sent, sources parsed, meal plan refusal.
- `alternatives_check_test`: BF16 filtering (allergen, traces, halal, salt, AI ideas) and the BF18 feedback row.
- `flutter test` needs a `.env` file (it is a bundled asset): copy `.env.example` to `.env` if there is none.

## 15. Known limitations and history worth knowing

- Never tested on a real device by the assistant; the owner tests through the APK. iOS has never been built.
- External services can be overloaded: Overpass (handled by the fallbacks). The AI server runs a local model: answers take several seconds; it must be started on a PC on the same network.
- On-device speech needs the phone's offline voice pack for the language; otherwise the mic shows "unavailable".
- Food logs, weight logs, meal plans, chat persistence and feedback are online only. Scans and favorites work offline and sync later.
- A history scan deleted on one phone stays in another phone's cache until a reinstall.
- foods.json has no saturated-fat column, so for searched foods the cholesterol rule only detects hydrogenated oil.
- Password reset uses Supabase's web page (no deep link inside the app).
- The microphone (speech_to_text, locales fr_FR, en_US, ar_MA) is used only in Chat and Food Search; `ar_MA` may not exist on some phones.
- Personal scores in history are stored at scan time. The product screen recomputes them live with the current profile.

## 16. How to work on this project

1. Read the relevant files before editing. Keep the existing style: comments, `setState`, small widgets, static or singleton services.
2. Translate every new string (FR, EN, AR), then run `flutter gen-l10n`.
3. New effects go in `widgets/effects/`, with the math commented and Reduce motion respected.
4. If you change the DB, append re-runnable SQL to `schema.sql` (`add column if not exists`, `drop policy if exists`) and add RLS for new tables.
5. Finish with `dart format lib test`, then `flutter analyze` (no new issues), then `flutter test` (all passing); add tests for new logic and build the APK if native code changed.
6. Explain results to the owner simply. They are a student and write in English, sometimes with French context.
