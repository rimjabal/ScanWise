# 3. Phase de conception

> Contrats d'opérations, GRASP, communication, classes de conception, objets, états, patterns, composants, déploiement et packages.  
> Cadrage cible : 3 maladies + RAG interne. Le code Flutter existant reste inchangé.

---

## 3.1 Contrats d'opérations

### OP-01 — `scanProduct(barcode)`

- **Responsabilités** : récupérer le produit, calculer les 2 scores, sauvegarder, afficher.
- **Exigences** : R6, R7, R9, R10, R11, R12, R23, R24.
- **Pré-conditions** : connecté, caméra/code manuel, maladie active disponible.
- **Post-conditions** : `Product`, `ScoreResult`, ligne `scans` ; `synced = 0` ; `diseaseScore` renseigné ; bannière si critère dépassé.

### OP-02 — `computeScore(product, profile)`

- **Responsabilités** : score général puis score maladie.
- **Exigences** : R10–R14.
- **Notes** : `0.6 × nutrition + 0.3 × additifs + 0.1 × bio`, plafond 49 si additif à risque élevé, puis règles maladie.
- **Post-conditions** : `ScoreResult` avec `rulesApplied`, `notes` et `sources`.

### OP-03 — `applyDiseaseRules(text, profile)`

- **Responsabilités** : détecter un dépassement de seuil et joindre la référence.
- **Exigences** : R12, R13.
- **Règles**

| Maladie | Critères | Sources |
|---|---|---|
| Diabète de type 2 | Sucres, glucides, index glycémique, fibres | OMS, ADA |
| Hypertension | Sel, sodium, potassium | OMS, DASH |
| Hypercholestérolémie | Graisses saturées, graisses trans, fibres | ESC/EAS |

- **Post-conditions** : `diseaseScore` ajusté, note traduite, source affichée, vibration si dépassement grave.

### OP-04 — `login(email, password)`

- **Responsabilités** : session Supabase, chargement du profil maladie, sync.
- **Post-conditions** : `Session`, `UserProfile`, langue appliquée, navigation `/home` ou `AuthError` traduit.

### OP-05 — `sync()`

- **Responsabilités** : réconcilier SQLite et Supabase.
- **Notes** : garde `_running`, suppression molle puis dure, `INSERT OR IGNORE`.
- **Post-conditions** : `synced = 1`, `remote_id`, historique et favoris à jour.

### OP-06 — `generateMealPlan(targets, profile)`

- **Responsabilités** : demander un plan au RAG puis garantir la conformité maladie.
- **Notes** : 2 régénérations max, sources affichées, `MedicalDisclaimer` conservé.
- **Post-conditions** : `MealPlan` sûr ou bannière avec référence.

---

## 3.2 GRASP

| Pattern | Décision |
|---|---|
| **Contrôleur** | Écrans → `ScoreService`, `AuthService`, `CloudSyncService`, `RagService`. |
| **Créateur** | `Product.fromApi()`, `DiseaseRule.fromJson()`, `AppRoutes.onGenerateRoute()`. |
| **Expert** | `Product.isOrganic()`, `ScoreResult.conflicts()`, `DiseaseRule.evaluate()`. |
| **Faible couplage** | Aucun écran ne parle directement à Supabase ni au serveur RAG. |
| **Forte cohésion** | `score_service.dart`, `personal_score_service.dart`, `rag_service.dart` (cible), `ocr_service.dart`. |
| **Polymorphisme** | Le comportement change selon la maladie active (diabète, hypertension, cholestérol). |
| **Fabrication pure** | `CloudSyncService`, `AdditiveService`, `KnowledgeBase`. |
| **Indirection** | `RagService` cache le retrieve + generate ; `LocationService` cache Overpass/Nominatim/Photon. |
| **Ne parle pas aux inconnus** | `ProductScreen` → services uniquement. |

---

## 3.3 Communication

![Enregistrer un scan](05_Conception_Communication/COM_01_EnregistrerScan.png)

![Calculer le score](05_Conception_Communication/COM_02_CalculerScore.png)

![Synchronisation](05_Conception_Communication/COM_03_Synchronisation.png)

---

## 3.4 Classes de conception

![Modèles](06_Conception_Classes_Objets/CLS_10_ConceptionModeles.png)

![Services](06_Conception_Classes_Objets/CLS_11_ConceptionServices.png)

`RagService` remplace l'ancien `AiService` : il interroge `KnowledgeBase`, puis génère une réponse citée. `PersonalScoreService` ne gère plus que 3 maladies.

---

## 3.5 Diagramme d'objets

![Objets](06_Conception_Classes_Objets/OBJ_01_Instantane.png)

Instantané : produit chocolat noir, utilisateur diabétique + hypertendu, maladie active = diabète, `diseaseScore = 31`, sources OMS/ADA, note `diabetesSugar = −21`.

---

## 3.6 États

![Scan](07_Conception_Etats_Transitions/STA_01_Scan.png)

![Sync](07_Conception_Etats_Transitions/STA_02_Sync.png)

![Auth](07_Conception_Etats_Transitions/STA_03_Auth.png)

L'état `DiseaseAlert` remplace l'ancien état d'allergie : il porte l'affichage de la source médicale.

---

## 3.7 Patterns

| Pattern | Emplacement |
|---|---|
| Singleton | `AuthService`, `ProfileService`, `StorageService`, `SettingsService` |
| Facade | `FoodApiService`, `RagService`, `SupabaseService` |
| Strategy | `PersonalScoreService` (3 stratégies maladie) |
| Repository | `StorageService` + `CloudSyncService` |
| Observer | `SettingsService` (`ValueNotifier`) |
| Factory Method | `AppRoutes`, `Product.fromApi()`, `UserProfile.fromRow()` |
| Adapter | `LocationService.nearbyStores()` |

![Patterns](08_Conception_Architecture/PAT_01_Patterns.png)

---

## 3.8 Composants et déploiement

![Composants](08_Conception_Architecture/CMP_01_Composants.png)

![Déploiement](08_Conception_Architecture/DEP_01_Deploiement.png)

Le nœud RAG est un serveur interne hébergé par l'équipe : modèle open source + base validée. Il n'y a plus de clé d'API Gemini dans `.env`.

![Packages](08_Conception_Architecture/PKG_01_Packages.png)

| Couche | Contenu |
|---|---|
| Présentation | `screens/`, `widgets/`, `widgets/effects/` |
| Contrôle | `routes.dart`, `score_service.dart`, `personal_score_service.dart`, `rag_service.dart` (cible) |
| Domaine | `models/`, `l10n/` |
| Infrastructure | `storage_service.dart`, `cloud_sync_service.dart`, `food_api_service.dart`, `schema.sql`, `assets/knowledge/` (cible) |

---

## 3.9 Conformité projet

| Contrainte | Traduction |
|---|---|
| `setState` + singletons, pas de Bloc | Services statiques/singletons, écrans `StatefulWidget`. |
| Score sur l'appareil | `ScoreService` indépendant du réseau et du RAG. |
| Local-first | `StorageService` = repository, `CloudSyncService` = adaptateur. |
| 3 langues + RTL | ARB et `EdgeInsetsDirectional`. |
| Sécurité | `MedicalDisclaimer` + sources affichées + prompt RAG limité à la base validée. |
| Nouveau cadrage | Uniquement dans les diagrammes ; aucun fichier `lib/` modifié. |
