# 2. Phase d'analyse

> Diagrammes de séquence « boîte noire », activités, interaction globale et classes de domaine.  
> Cadrage : **3 maladies** et **RAG interne** ; le code Flutter reste inchangé.

---

## 2.1 Descriptions détaillées

### UC-01 — Scanner et afficher le score maladie

**Pré-conditions** : connecté, caméra autorisée, maladie choisie.

**Nominal**

1. Ouverture de `/scanner`, viseur `ScannerOverlay`.
2. Code EAN détecté, vibration courte.
3. `FoodApiService.fetchProduct(barcode)`.
4. `ScoreService.score()` puis `PersonalScoreService.apply()` avec la maladie active.
5. `addScan()` en SQLite (`synced = 0`), `sync()` en arrière-plan.
6. Fiche produit : score général, score maladie, notes et sources.

**Secondaires** : A1 saisie manuelle ; A2 cache hors ligne ; A3 produit introuvable → photo.

**Exceptions** : E1 caméra refusée ; E2 critère maladie dépassé → bannière + source affichée ; E3 produit introuvable → photo des ingrédients.

**Post-conditions** : `Product`, `ScoreResult`, ligne `scans`, `rulesApplied` et `sources` renseignés.

---

### UC-02 — Photo des ingrédients

1. `image_picker` → photo de l'étiquette.
2. ML Kit OCR → texte éditable.
3. `estimateFromText()` → score local estimé.
4. `RagService.analyzeIngredients(text, maladie)` → explication sourcée.
5. `addPhotoScan()` → `source = 'photo'`.

**Exception** : RAG indisponible → estimation locale conservée, mention « sources indisponibles ».

---

### UC-03 — Authentification

1. Validation email/mot de passe.
2. `AuthService.login()` → Supabase `signInWithPassword`.
3. `ProfileService.load()` → maladie active (diabète / hypertension / cholestérol).
4. Langue appliquée, `sync()` lancée, navigation `/home`.

**Secondaires** : register, reset password, confirmation email.  
**Exceptions** : identifiants invalides, compte existant, mot de passe faible, réseau absent → `AuthError` traduit.

---

### UC-04 — Recherche alimentaire

1. Parse « 2 eggs », « 150 g riz » ou dictée vocale.
2. `foods.json` (aliments marocains) → OFF → estimation RAG.
3. Curseur de grammes → kcal/macros recalculés.
4. `applyDiseaseRules()` → avertissements selon la maladie.
5. « Add to today » → `GymService.addFood()`.

---

### UC-05 — Objectifs Gym

`NutritionCalcService.compute()` : BMR Mifflin-St Jeor, TDEE, calories ±400/−500, protéines 1.6/2.0/1.8 g/kg, lipides 25 %, glucides reste, IMC et timeline. `PersonalScoreService` ajoute les limites sucre/sodium/gras selon la maladie.

---

### UC-06 — Plan de repas sûr

RAG → JSON 4 repas → `checkDiseaseRules()` sur chaque aliment → régénération (2 essais max) → bannière si critère persistant → `saveMealPlan()`.

---

### UC-07 — Synchronisation

`CloudSyncService.sync(db, uid)` avec garde `_running` : push scans `synced=0`, `remote_id`, suppressions, favoris, pull distant (limite 200), `INSERT OR IGNORE`. Erreur réseau = arrêt silencieux, retry plus tard.

---

## 2.2 Séquences système

![Auth](02_Analyse_Sequences/SEQ_01_Auth.png)

![Scan](02_Analyse_Sequences/SEQ_02_ScanProduit.png)

![Score maladie](02_Analyse_Sequences/SEQ_03_ScorePersonnalise.png)

![Photo OCR](02_Analyse_Sequences/SEQ_04_PhotoOCR.png)

![Recherche](02_Analyse_Sequences/SEQ_05_RechercheAliment.png)

![Gym](02_Analyse_Sequences/SEQ_06_CalculGym.png)

![Plan repas](02_Analyse_Sequences/SEQ_07_PlanRepas.png)

![Sync](02_Analyse_Sequences/SEQ_08_SyncHorsLigne.png)

![Chat RAG](02_Analyse_Sequences/SEQ_09_ChatIA.png)

![Carte](02_Analyse_Sequences/SEQ_10_CarteMagasins.png)

---

## 2.3 Activités

![Scan et score](03_Analyse_Activites_Interaction/ACTV_01_ScanScore.png)

![Authentification](03_Analyse_Activites_Interaction/ACTV_02_Authentification.png)

![Synchronisation](03_Analyse_Activites_Interaction/ACTV_03_Synchronisation.png)

![Plan de repas](03_Analyse_Activites_Interaction/ACTV_04_PlanRepas.png)

![Interaction globale](03_Analyse_Activites_Interaction/IO_01_GlobalInteraction.png)

---

## 2.4 Classes de domaine

![Classes de domaine](04_Analyse_Classes_Domaine/CLS_01_ClassesDomaine.png)

La classe `DiseaseRule` porte le code maladie, ses critères et ses références. `UserProfile` limite `maladies` à **0..3** éléments et désigne une `maladieActive`. `ScoreResult` expose `diseaseScore`, `rulesApplied` et `sources`.

![Classes BCE](04_Analyse_Classes_Domaine/CLS_02_BCE.png)

| Stéréotype | Rôle | Exemples |
|---|---|---|
| `<<Boundary>>` | Interface avec l'acteur | `ScannerScreen`, `ProductScreen`, `ProfileSetupScreen` |
| `<<Control>>` | Orchestre les scénarios | `ScanController`, `ScoreController`, `SyncController` |
| `<<Entity>>` | Données du domaine | `Product`, `UserProfile`, `DiseaseRule`, `ScoreResult` |
