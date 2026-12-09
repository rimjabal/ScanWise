# Checklist des diagrammes ScanWise

**42 / 42 diagrammes générés en PNG.**  
Chaque case cochée signifie : source `.mmd` présente, rendu Mermaid sans erreur, `.png` présent dans le dossier thématique.

> Rappel : le nouveau cadrage (3 maladies + moteur RAG interne) est appliqué **aux diagrammes seulement**. Le code Flutter n'est pas modifié.

> ⭐ **Pour la séance d’encadrement**, ne projette pas les 42 : ouvre **[ScanWise_COO_Format_Cours.pdf](ScanWise_COO_Format_Cours.pdf)** (26 diagrammes UML redessinés dans le style de `EMSI COO.pdf`, dont **toutes les séquences et toutes les activités**). L’ordre des 15 diagrammes clés et les explications sont dans [07_Soutenance_Plan_Prof.md](07_Soutenance_Plan_Prof.md).

---

## ✅ 01_Definition_Besoins — 7 / 7

- [x] [ACT_00_Acteurs](01_Definition_Besoins/ACT_00_Acteurs.png) — acteurs : utilisateur, RAG interne, base validée, Supabase, OFF, OSM, appareil
- [x] [CTX_01_ContexteStatique](01_Definition_Besoins/CTX_01_ContexteStatique.png) — exigences ↔ acteurs
- [x] [UC_00_VueGlobale](01_Definition_Besoins/UC_00_VueGlobale.png) — 12 cas d'utilisation globaux
- [x] [UC_01_AuthProfil](01_Definition_Besoins/UC_01_AuthProfil.png) — compte et choix de la maladie
- [x] [UC_02_ScanScore](01_Definition_Besoins/UC_02_ScanScore.png) — scan, score général, score maladie, sources
- [x] [UC_03_FoodGym](01_Definition_Besoins/UC_03_FoodGym.png) — aliments locaux, Gym, plan adapté
- [x] [UC_04_AI_Services](01_Definition_Besoins/UC_04_AI_Services.png) — RAG, sources, sync, carte, hors ligne

## ✅ 02_Analyse_Sequences — 10 / 10

- [x] [SEQ_01_Auth](02_Analyse_Sequences/SEQ_01_Auth.png) — login / register / profil maladie
- [x] [SEQ_02_ScanProduit](02_Analyse_Sequences/SEQ_02_ScanProduit.png) — caméra → produit → score maladie
- [x] [SEQ_03_ScorePersonnalise](02_Analyse_Sequences/SEQ_03_ScorePersonnalise.png) — 3 règles + références OMS/ADA/DASH/ESC
- [x] [SEQ_04_PhotoOCR](02_Analyse_Sequences/SEQ_04_PhotoOCR.png) — OCR + analyse RAG sourcée
- [x] [SEQ_05_RechercheAliment](02_Analyse_Sequences/SEQ_05_RechercheAliment.png) — local → OFF → estimation RAG
- [x] [SEQ_06_CalculGym](02_Analyse_Sequences/SEQ_06_CalculGym.png) — BMR/TDEE/macros + contrainte maladie
- [x] [SEQ_07_PlanRepas](02_Analyse_Sequences/SEQ_07_PlanRepas.png) — génération RAG + vérification 3 maladies
- [x] [SEQ_08_SyncHorsLigne](02_Analyse_Sequences/SEQ_08_SyncHorsLigne.png) — SQLite ↔ Supabase
- [x] [SEQ_09_ChatIA](02_Analyse_Sequences/SEQ_09_ChatIA.png) — chat RAG avec citations
- [x] [SEQ_10_CarteMagasins](02_Analyse_Sequences/SEQ_10_CarteMagasins.png) — GPS + Overpass + repli

## ✅ 03_Analyse_Activites_Interaction — 5 / 5

- [x] [ACTV_01_ScanScore](03_Analyse_Activites_Interaction/ACTV_01_ScanScore.png) — décision critère maladie
- [x] [ACTV_02_Authentification](03_Analyse_Activites_Interaction/ACTV_02_Authentification.png) — profil 3 maladies
- [x] [ACTV_03_Synchronisation](03_Analyse_Activites_Interaction/ACTV_03_Synchronisation.png) — garde anti-concurrence
- [x] [ACTV_04_PlanRepas](03_Analyse_Activites_Interaction/ACTV_04_PlanRepas.png) — régénération maximum 3 fois
- [x] [IO_01_GlobalInteraction](03_Analyse_Activites_Interaction/IO_01_GlobalInteraction.png) — flux global

## ✅ 04_Analyse_Classes_Domaine — 2 / 2

- [x] [CLS_01_ClassesDomaine](04_Analyse_Classes_Domaine/CLS_01_ClassesDomaine.png) — `DiseaseRule` + 3 maladies
- [x] [CLS_02_BCE](04_Analyse_Classes_Domaine/CLS_02_BCE.png) — Boundary / Control / Entity

## ✅ 05_Conception_Communication — 3 / 3

- [x] [COM_01_EnregistrerScan](05_Conception_Communication/COM_01_EnregistrerScan.png) — messages numérotés 1, 2, 3
- [x] [COM_02_CalculerScore](05_Conception_Communication/COM_02_CalculerScore.png) — appel à la base de connaissances
- [x] [COM_03_Synchronisation](05_Conception_Communication/COM_03_Synchronisation.png) — push / pull

## ✅ 06_Conception_Classes_Objets — 3 / 3

- [x] [CLS_10_ConceptionModeles](06_Conception_Classes_Objets/CLS_10_ConceptionModeles.png) — modèles cibles
- [x] [CLS_11_ConceptionServices](06_Conception_Classes_Objets/CLS_11_ConceptionServices.png) — `RagService` + `KnowledgeBase`
- [x] [OBJ_01_Instantane](06_Conception_Classes_Objets/OBJ_01_Instantane.png) — chocolat noir, diabète, sources OMS/ADA

## ✅ 07_Conception_Etats_Transitions — 3 / 3

- [x] [STA_01_Scan](07_Conception_Etats_Transitions/STA_01_Scan.png) — état `DiseaseAlert`
- [x] [STA_02_Sync](07_Conception_Etats_Transitions/STA_02_Sync.png) — Pending → Synced → UpToDate
- [x] [STA_03_Auth](07_Conception_Etats_Transitions/STA_03_Auth.png) — ProfileSetup = maladie

## ✅ 08_Conception_Architecture — 4 / 4

- [x] [PAT_01_Patterns](08_Conception_Architecture/PAT_01_Patterns.png) — Singleton, Facade, Strategy, Repository, Observer
- [x] [CMP_01_Composants](08_Conception_Architecture/CMP_01_Composants.png) — serveur RAG interne + base validée
- [x] [DEP_01_Deploiement](08_Conception_Architecture/DEP_01_Deploiement.png) — téléphone, Supabase, RAG hébergé, OFF, OSM
- [x] [PKG_01_Packages](08_Conception_Architecture/PKG_01_Packages.png) — couches cibles dont `rag_service.dart`

## ✅ 09_Diagrammes_Supplementaires — 5 / 5

- [x] [FLOW_01_Navigation](09_Diagrammes_Supplementaires/FLOW_01_Navigation.png) — routes Flutter
- [x] [ERD_01_Supabase](09_Diagrammes_Supplementaires/ERD_01_Supabase.png) — `HEALTH_CONDITIONS` (3 maladies max)
- [x] [ERD_02_SQLite](09_Diagrammes_Supplementaires/ERD_02_SQLite.png) — `disease_score` dans les scans
- [x] [TIME_01_RAG_Sources](09_Diagrammes_Supplementaires/TIME_01_RAG_Sources.png) — retrieve → generate → citations
- [x] [FLOW_02_FormuleScore](09_Diagrammes_Supplementaires/FLOW_02_FormuleScore.png) — 0.6 N + 0.3 A + 0.1 O puis maladie

---

## Récapitulatif

| Dossier | Nombre | État |
|---|---:|---|
| 01_Definition_Besoins | 7 | ✅ |
| 02_Analyse_Sequences | 10 | ✅ |
| 03_Analyse_Activites_Interaction | 5 | ✅ |
| 04_Analyse_Classes_Domaine | 2 | ✅ |
| 05_Conception_Communication | 3 | ✅ |
| 06_Conception_Classes_Objets | 3 | ✅ |
| 07_Conception_Etats_Transitions | 3 | ✅ |
| 08_Conception_Architecture | 4 | ✅ |
| 09_Diagrammes_Supplementaires | 5 | ✅ |
| **Total** | **42** | **42 / 42** |

---

## Ce qui a changé dans les diagrammes

- ❌ Ancien : « Gemini API », « clé .env », modèles `gemini-3.5-flash-lite` / `gemini-2.5-flash`.
- ✅ Nouveau : moteur **RAG open source hébergé par l'équipe** + base de connaissances validée + citations.
- ❌ Ancien : choix multiples de régimes/conditions (végétarien, halal, thyroïde, grossesse, allergies…).
- ✅ Nouveau : **3 maladies uniquement** — diabète de type 2, hypertension artérielle, hypercholestérolémie.
- ❌ Ancien : `allergyContains` / `allergyTraces` comme axe de sécurité principal.
- ✅ Nouveau : `diseaseScore`, `rulesApplied`, `sources` et `DiseaseRule` avec seuils OMS/ADA/DASH/ESC.
- ❌ Ancien : `AiService`.
- ✅ Nouveau : `RagService` + `KnowledgeBase` dans les classes de conception cibles.
