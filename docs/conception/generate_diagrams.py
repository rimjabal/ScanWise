# -*- coding: utf-8 -*-
"""Regenerate every PNG diagram of the ScanWise COO dossier.

Usage:
    python generate_diagrams.py

Each diagram is stored in a themed subfolder next to this script:
    <theme>/<NAME>.mmd  and  <theme>/<NAME>.png

Nouveau cadrage (diagrammes uniquement, code Flutter inchangé) :
    - 3 maladies chroniques : diabète de type 2, hypertension, cholestérol.
    - Intelligence = moteur RAG open source hébergé par l'équipe + base validée.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
MMDC = Path(
    r"C:\Users\ASUS\AppData\Local\Temp\opencode\mmdc\node_modules\.bin\mmdc.cmd"
)

FOLDERS: dict[str, str] = {
    # 1. Définition des besoins
    "ACT_00_Acteurs": "01_Definition_Besoins",
    "CTX_01_ContexteStatique": "01_Definition_Besoins",
    "UC_00_VueGlobale": "01_Definition_Besoins",
    "UC_01_AuthProfil": "01_Definition_Besoins",
    "UC_02_ScanScore": "01_Definition_Besoins",
    "UC_03_FoodGym": "01_Definition_Besoins",
    "UC_04_AI_Services": "01_Definition_Besoins",
    # 2. Analyse — séquences
    "SEQ_01_Auth": "02_Analyse_Sequences",
    "SEQ_02_ScanProduit": "02_Analyse_Sequences",
    "SEQ_03_ScorePersonnalise": "02_Analyse_Sequences",
    "SEQ_04_PhotoOCR": "02_Analyse_Sequences",
    "SEQ_05_RechercheAliment": "02_Analyse_Sequences",
    "SEQ_06_CalculGym": "02_Analyse_Sequences",
    "SEQ_07_PlanRepas": "02_Analyse_Sequences",
    "SEQ_08_SyncHorsLigne": "02_Analyse_Sequences",
    "SEQ_09_ChatIA": "02_Analyse_Sequences",
    "SEQ_10_CarteMagasins": "02_Analyse_Sequences",
    # 3. Analyse — activités et interaction
    "ACTV_01_ScanScore": "03_Analyse_Activites_Interaction",
    "ACTV_02_Authentification": "03_Analyse_Activites_Interaction",
    "ACTV_03_Synchronisation": "03_Analyse_Activites_Interaction",
    "ACTV_04_PlanRepas": "03_Analyse_Activites_Interaction",
    "IO_01_GlobalInteraction": "03_Analyse_Activites_Interaction",
    # 4. Analyse — classes de domaine
    "CLS_01_ClassesDomaine": "04_Analyse_Classes_Domaine",
    "CLS_02_BCE": "04_Analyse_Classes_Domaine",
    # 5. Conception — communication
    "COM_01_EnregistrerScan": "05_Conception_Communication",
    "COM_02_CalculerScore": "05_Conception_Communication",
    "COM_03_Synchronisation": "05_Conception_Communication",
    # 6. Conception — classes et objets
    "CLS_10_ConceptionModeles": "06_Conception_Classes_Objets",
    "CLS_11_ConceptionServices": "06_Conception_Classes_Objets",
    "OBJ_01_Instantane": "06_Conception_Classes_Objets",
    # 7. Conception — états
    "STA_01_Scan": "07_Conception_Etats_Transitions",
    "STA_02_Sync": "07_Conception_Etats_Transitions",
    "STA_03_Auth": "07_Conception_Etats_Transitions",
    # 8. Conception — architecture
    "PAT_01_Patterns": "08_Conception_Architecture",
    "CMP_01_Composants": "08_Conception_Architecture",
    "DEP_01_Deploiement": "08_Conception_Architecture",
    "PKG_01_Packages": "08_Conception_Architecture",
    # 9. Supplémentaires
    "FLOW_01_Navigation": "09_Diagrammes_Supplementaires",
    "ERD_01_Supabase": "09_Diagrammes_Supplementaires",
    "ERD_02_SQLite": "09_Diagrammes_Supplementaires",
    "TIME_01_RAG_Sources": "09_Diagrammes_Supplementaires",
    "FLOW_02_FormuleScore": "09_Diagrammes_Supplementaires",
}

DIAGRAMS: dict[str, str] = {}

# ---------------------------------------------------------------------------
# 1. DÉFINITION DES BESOINS
# ---------------------------------------------------------------------------

DIAGRAMS["ACT_00_Acteurs"] = r"""
flowchart LR
  U0["Utilisateur non connecté"] -->|"généralise"| U["Utilisateur"]
  U -->|"primary"| SYS["ScanWise"]
  RAG["Moteur RAG interne open source<br/>hébergé par l'équipe"] -->|"secondary"| SYS
  KB["Base de connaissances nutritionnelles validée<br/>OMS · ADA · DASH · ESC/EAS"] -->|"secondary"| RAG
  DB["Supabase Auth + Postgres + Storage"] -->|"secondary"| SYS
  OFF["Open Food Facts<br/>produits locaux marocains"] -->|"secondary"| SYS
  OSM["OpenStreetMap / Overpass / Nominatim"] -->|"secondary"| SYS
  DEV["Appareil : caméra, GPS, gyroscope, micro"] -->|"secondary"| SYS
  classDef actor fill:#F6F4EF,stroke:#141414,color:#141414;
  classDef sys fill:#ECE9E1,stroke:#141414,color:#141414;
  class U,U0,RAG,KB,DB,OFF,OSM,DEV actor;
  class SYS sys;
"""

DIAGRAMS["CTX_01_ContexteStatique"] = r"""
flowchart LR
  U["Utilisateur"] --> G1["R1–R5<br/>Compte, maladie, langue FR/EN/AR"]
  U --> G2["R6–R11<br/>Scan, score général, score maladie"]
  U --> G3["R12–R18<br/>Produit, explications RAG, alternatives locales"]
  U --> G4["R19–R22<br/>Food, Gym, plan de repas adapté"]
  U --> G5["R23–R30<br/>Map, sync, hors ligne, paramètres"]
  RAG["Moteur RAG interne"] --> G3
  KB["Base validée OMS/ADA/DASH/ESC"] --> RAG
  DB["Supabase"] --> G1
  DB --> G5
  OFF["Open Food Facts + produits locaux"] --> G2
  OFF --> G3
  OSM["OpenStreetMap"] --> G5
  classDef actor fill:#F6F4EF,stroke:#141414,color:#141414;
  classDef req fill:#ECE9E1,stroke:#141414,color:#141414;
  class U,RAG,KB,DB,OFF,OSM actor;
  class G1,G2,G3,G4,G5 req;
"""

DIAGRAMS["UC_00_VueGlobale"] = r"""
flowchart TB
  USER["Utilisateur « primary »"]
  subgraph SYS["Système ScanWise"]
    UC1(("S'authentifier"))
    UC2(("Renseigner sa maladie"))
    UC3(("Scanner un produit"))
    UC4(("Voir le score général"))
    UC5(("Voir le score adapté à la maladie"))
    UC6(("Rechercher un aliment local"))
    UC7(("Gérer le Gym"))
    UC8(("Générer un plan de repas"))
    UC9(("Discuter avec le moteur RAG"))
    UC10(("Consulter historique / favoris"))
    UC11(("Trouver un magasin"))
    UC12(("Configurer l'application"))
  end
  USER --- UC1
  USER --- UC2
  USER --- UC3
  USER --- UC4
  USER --- UC5
  USER --- UC6
  USER --- UC7
  USER --- UC8
  USER --- UC9
  USER --- UC10
  USER --- UC11
  USER --- UC12
  UC3 -.->|"<<include>>"| UC4
  UC4 -.->|"<<include>>"| UC5
  UC5 -.->|"<<include>>"| UC2
  UC5 -.->|"<<extend>>"| UC9
  UC8 -.->|"<<extend>>"| UC7
  classDef uc fill:#FFFFFF,stroke:#141414,color:#141414;
  class UC1,UC2,UC3,UC4,UC5,UC6,UC7,UC8,UC9,UC10,UC11,UC12 uc;
"""

DIAGRAMS["UC_01_AuthProfil"] = r"""
flowchart TB
  USER["Utilisateur"]
  subgraph SYS["Sous-système Compte & Profil"]
    UC1(("S'inscrire"))
    UC2(("Se connecter"))
    UC3(("Mot de passe oublié"))
    UC4(("Choisir sa maladie : diabète / hypertension / cholestérol"))
    UC5(("Modifier l'avatar"))
    UC6(("Choisir langue FR/EN/AR et thème"))
    UC7(("Se déconnecter"))
  end
  SUP["Supabase « secondary »"]
  USER --- UC1
  USER --- UC2
  USER --- UC3
  USER --- UC4
  USER --- UC5
  USER --- UC6
  USER --- UC7
  UC1 -.->|"<<include>>"| UC4
  UC2 -.->|"<<extend>>"| UC3
  UC4 --- SUP
  UC5 --- SUP
  classDef uc fill:#FFFFFF,stroke:#141414,color:#141414;
  class UC1,UC2,UC3,UC4,UC5,UC6,UC7 uc;
"""

DIAGRAMS["UC_02_ScanScore"] = r"""
flowchart TB
  USER["Utilisateur"]
  subgraph SYS["Sous-système Scan & Score"]
    UC1(("Scanner le code-barres"))
    UC2(("Saisir le code manuellement"))
    UC3(("Photographier les ingrédients"))
    UC4(("Récupérer le produit"))
    UC5(("Calculer le score général 0–100"))
    UC6(("Calculer le score maladie"))
    UC7(("Appliquer les critères nutritionnels"))
    UC8(("Afficher les sources médicales"))
    UC9(("Proposer des alternatives locales"))
    UC10(("Ajouter aux favoris"))
  end
  OFF["Open Food Facts « secondary »"]
  RAG["Moteur RAG interne « secondary »"]
  USER --- UC1
  USER --- UC2
  USER --- UC3
  USER --- UC4
  USER --- UC5
  USER --- UC6
  USER --- UC7
  USER --- UC8
  USER --- UC9
  USER --- UC10
  UC1 -.->|"<<include>>"| UC4
  UC2 -.->|"<<generalise>>"| UC1
  UC3 -.->|"<<extend>>"| UC1
  UC4 -.->|"<<include>>"| UC5
  UC5 -.->|"<<include>>"| UC6
  UC6 -.->|"<<include>>"| UC7
  UC7 -.->|"<<extend>>"| UC8
  UC9 -.->|"<<extend>>"| UC4
  UC4 --- OFF
  UC8 --- RAG
  classDef uc fill:#FFFFFF,stroke:#141414,color:#141414;
  class UC1,UC2,UC3,UC4,UC5,UC6,UC7,UC8,UC9,UC10 uc;
"""

DIAGRAMS["UC_03_FoodGym"] = r"""
flowchart TB
  USER["Utilisateur"]
  subgraph SYS["Sous-système Food & Gym"]
    UC1(("Rechercher un aliment local"))
    UC2(("Ajouter à la journée"))
    UC3(("Renseigner le profil Gym"))
    UC4(("Calculer BMR / TDEE / macros"))
    UC5(("Suivre le poids"))
    UC6(("Générer un plan adapté à la maladie"))
    UC7(("Demander une explication sourcée"))
  end
  RAG["Moteur RAG interne « secondary »"]
  KB["Base validée « secondary »"]
  USER --- UC1
  USER --- UC2
  USER --- UC3
  USER --- UC4
  USER --- UC5
  USER --- UC6
  USER --- UC7
  UC1 -.->|"<<include>>"| UC2
  UC3 -.->|"<<include>>"| UC4
  UC4 -.->|"<<include>>"| UC6
  UC6 -.->|"<<extend>>"| UC7
  UC7 --- RAG
  RAG --- KB
  classDef uc fill:#FFFFFF,stroke:#141414,color:#141414;
  class UC1,UC2,UC3,UC4,UC5,UC6,UC7 uc;
"""

DIAGRAMS["UC_04_AI_Services"] = r"""
flowchart TB
  USER["Utilisateur"]
  subgraph SYS["Sous-système Services transverses"]
    UC1(("Discuter avec le moteur RAG"))
    UC2(("Analyser une photo d'ingrédients"))
    UC3(("Consulter les sources médicales"))
    UC4(("Voir l'historique"))
    UC5(("Gérer les favoris"))
    UC6(("Synchroniser les données"))
    UC7(("Trouver les magasins proches"))
    UC8(("Consulter hors ligne"))
  end
  RAG["Moteur RAG interne"]
  KB["Base OMS/ADA/DASH/ESC"]
  MAP["OpenStreetMap / Overpass"]
  DB["Supabase + SQLite"]
  USER --- UC1
  USER --- UC2
  USER --- UC3
  USER --- UC4
  USER --- UC5
  USER --- UC6
  USER --- UC7
  USER --- UC8
  UC1 --- RAG
  UC2 --- RAG
  UC3 --- KB
  UC4 -.->|"<<include>>"| UC6
  UC5 -.->|"<<include>>"| UC6
  UC8 -.->|"<<include>>"| UC6
  UC6 --- DB
  UC7 --- MAP
  classDef uc fill:#FFFFFF,stroke:#141414,color:#141414;
  class UC1,UC2,UC3,UC4,UC5,UC6,UC7,UC8 uc;
"""

# ---------------------------------------------------------------------------
# 2. ANALYSE — séquences système « boîte noire »
# ---------------------------------------------------------------------------

DIAGRAMS["SEQ_01_Auth"] = r"""
sequenceDiagram
  actor U as Utilisateur
  participant S as LoginScreen / RegisterScreen
  participant A as AuthService
  participant SUP as Supabase Auth
  participant P as ProfileService

  U->>S: saisit email + mot de passe
  S->>S: validation du formulaire
  S->>A: login(email, password) ou register(...)
  A->>SUP: signInWithPassword / signUp
  alt identifiants valides
    SUP-->>A: Session + user
    A->>P: load()
    P-->>A: UserProfile (maladie = diabète / hypertension / cholestérol)
    A-->>S: null (succès)
    S-->>U: navigation vers /home
  else email à confirmer
    SUP-->>A: session vide
    A-->>S: confirmEmailSent
    S-->>U: SnackBar « confirmez votre email »
  else erreur
    SUP-->>A: AuthException
    A-->>S: AuthError traduit
    S-->>U: SnackBar d'erreur
  end
"""

DIAGRAMS["SEQ_02_ScanProduit"] = r"""
sequenceDiagram
  actor U as Utilisateur
  participant S as ScannerScreen
  participant M as mobile_scanner
  participant API as FoodApiService
  participant DB as StorageService
  participant SC as ScoreService
  participant PS as PersonalScoreService

  U->>S: ouvre /scanner
  S->>M: démarrer la caméra
  M-->>S: code EAN-13 détecté + vibration
  S->>API: fetchProduct(barcode)
  alt en ligne et produit trouvé
    API-->>S: Product
  else hors ligne
    S->>DB: getCachedProduct(barcode)
    DB-->>S: Product (copie locale)
  else introuvable
    API-->>S: null
    S-->>U: proposer la photo des ingrédients
  end
  S->>SC: score(product, profile)
  SC->>PS: apply(base, product, profile)
  PS->>PS: applique la maladie choisie et ses sources
  PS-->>SC: ScoreResult (score maladie + notes + sources)
  SC-->>S: ScoreResult
  S->>DB: addScan(product, score)
  Note over DB: sync() lancé en arrière-plan
  S-->>U: affiche /product
"""

DIAGRAMS["SEQ_03_ScorePersonnalise"] = r"""
sequenceDiagram
  participant S as ProductScreen
  participant SC as ScoreService
  participant AD as AdditiveService
  participant PS as PersonalScoreService
  participant KB as Base de connaissances
  participant PR as ProfileService

  S->>PR: current
  PR-->>S: UserProfile (maladie active)
  S->>SC: score(product, profile)
  SC->>AD: lookup(additivesTags)
  AD-->>SC: List~Additive~ (pire risque en premier)
  SC->>SC: nutrition = 0.6 × grade + 0.3 × additifs + 0.1 × bio
  SC->>PS: apply(base, product, profile)
  PS->>KB: règles de la maladie
  KB-->>PS: seuils + références
  alt diabète de type 2
    PS->>PS: sucres, glucides, index glycémique, fibres — OMS/ADA
  else hypertension
    PS->>PS: sel, sodium, potassium — OMS/DASH
  else hypercholestérolémie
    PS->>PS: graisses saturées, graisses trans, fibres — ESC/EAS
  end
  PS-->>SC: ScoreResult (score maladie, notes, sources)
  SC-->>S: ScoreResult complet
"""

DIAGRAMS["SEQ_04_PhotoOCR"] = r"""
sequenceDiagram
  actor U as Utilisateur
  participant S as IngredientPhotoScreen
  participant PK as image_picker
  participant OCR as OcrService (ML Kit)
  participant SC as ScoreService
  participant RAG as RagService (RAG interne)
  participant KB as Base de connaissances

  U->>S: photographie la liste d'ingrédients
  S->>PK: pickImage()
  PK-->>S: File
  S->>OCR: recognizeText(File)
  OCR-->>S: texte brut (latin)
  S-->>U: champ de texte éditable
  U->>S: corrige puis valide
  S->>SC: estimateFromText(text)
  SC-->>S: ScoreResult estimé (E-nombres)
  S->>RAG: analyzeIngredients(text, maladie)
  RAG->>KB: retrieve(extraits pertinents)
  KB-->>RAG: règles + sources
  alt RAG disponible
    RAG-->>S: explication sourcée
  else RAG indisponible
    RAG-->>S: null
    Note over S: estimation locale conservée, sans source externe
  end
  S->>S: addPhotoScan(name, general, scoreMaladie)
  S-->>U: score « Estimated » + références si disponibles
"""

DIAGRAMS["SEQ_05_RechercheAliment"] = r"""
sequenceDiagram
  actor U as Utilisateur
  participant S as FoodSearchScreen
  participant FS as FoodSearchService
  participant OFFAPI as Open Food Facts / produits locaux
  participant RAG as RagService
  participant NC as NutritionCalcService
  participant GY as GymService

  U->>S: « 2 eggs » / « 150 g riz » / dictée vocale
  S->>FS: parseQuery(texte)
  FS-->>S: FoodQuery(nom, quantité, unité)
  S->>FS: search(query)
  FS->>FS: searchLocal(foods.json, aliments marocains)
  alt résultat local
    FS-->>S: FoodItem (source = local)
  else sinon
    FS->>OFFAPI: cgi/search.pl
    OFFAPI-->>FS: produits
    alt produit trouvé
      FS-->>S: FoodItem (source = openfoodfacts)
    else sinon
      FS->>RAG: estimateFood(query, maladie)
      RAG-->>FS: FoodItem (source = rag, « Estimated »)
    end
  end
  S->>NC: scale(food, grams) + applyDiseaseRules
  NC-->>S: kcal, macros, avertissements maladie
  U->>S: « Add to today »
  S->>GY: addFood(food, name, grams)
"""

DIAGRAMS["SEQ_06_CalculGym"] = r"""
sequenceDiagram
  actor U as Utilisateur
  participant GP as GymProfileScreen
  participant G as GymScreen
  participant NC as NutritionCalcService
  participant PS as PersonalScoreService
  participant GY as GymService
  participant DB as Supabase

  U->>GP: âge, sexe, taille, poids, objectif, activité
  GP->>DB: upsert colonnes Gym du profil
  GP-->>G: profil mis à jour
  G->>NC: compute(profile)
  NC->>NC: BMR = 10·kg + 6.25·cm − 5·age ± constant
  NC->>NC: TDEE = BMR × facteur(1..5)
  NC->>NC: kcal = TDEE ± 400/−500 (plancher 1500/1200)
  NC->>NC: protéines 1.6/2.0/1.8 g/kg, lipides 25 %, glucides reste
  NC->>NC: IMC + timeline (0.5 ou 0.25 kg/semaine)
  NC-->>G: GymTargets (kcal, macros, BMI, semaines)
  G->>PS: contrainte maladie sur les macros
  PS-->>G: limites sucre / sodium / gras selon profil
  G->>GY: todayFoods() + weights()
  GY-->>G: totaux du jour + historique de poids
  G-->>U: objectifs compatibles maladie, anneau macro, graphique
"""

DIAGRAMS["SEQ_07_PlanRepas"] = r"""
sequenceDiagram
  actor U as Utilisateur
  participant S as MealPlanScreen
  participant RAG as RagService (RAG interne)
  participant KB as Base de connaissances
  participant PS as PersonalScoreService
  participant DB as GymService

  U->>S: demande un plan d'une journée adapté à sa maladie
  S->>RAG: generateMealPlan(targets, maladie)
  RAG->>KB: retrieve(recettes compatibles + sources)
  KB-->>RAG: extraits validés
  RAG-->>S: JSON {petit-déj, déjeuner, collation, dîner}
  loop maximum 3 tentatives
    S->>PS: checkDiseaseRules(chaque aliment)
    alt critère incompatible
      PS-->>S: maladie + aliment + source
      S->>RAG: regenerate(raison)
      RAG-->>S: nouveau JSON
    else plan conforme
      PS-->>S: aucun critère dépassé
    end
  end
  alt critère persistant
    S-->>U: bannière + plan signalé avec source
  else plan validé
    S-->>U: 4 repas conformes aux macros et à la maladie
  end
  U->>S: Save
  S->>DB: saveMealPlan(title, kcal, plan)
"""

DIAGRAMS["SEQ_08_SyncHorsLigne"] = r"""
sequenceDiagram
  participant ST as StorageService
  participant CS as CloudSyncService
  participant L as SQLite (scanwise.db)
  participant SUP as Supabase

  ST->>CS: sync(db, uid)
  CS->>CS: garde _running (une seule sync à la fois)
  CS->>L: SELECT scans WHERE synced=0 AND deleted=0
  L-->>CS: scans locaux
  CS->>SUP: insert scans
  SUP-->>CS: remote_id
  CS->>L: UPDATE synced=1, remote_id=...
  CS->>L: SELECT scans WHERE deleted=1
  CS->>SUP: delete by remote_id
  CS->>L: SELECT favorites WHERE synced=0
  CS->>SUP: upsert favorites (user_id, barcode)
  CS->>L: apply deleted favorites
  CS->>SUP: SELECT scans + favorites distants (limit 200)
  SUP-->>CS: lignes distantes
  CS->>L: INSERT OR IGNORE (nouvelles lignes)
  Note over CS: toute erreur arrête la sync silencieusement, retry plus tard
"""

DIAGRAMS["SEQ_09_ChatIA"] = r"""
sequenceDiagram
  actor U as Utilisateur
  participant S as ChatScreen
  participant MIC as speech_to_text
  participant RAG as RagService (RAG interne)
  participant KB as Base de connaissances
  participant CH as ChatHistoryService
  participant SUP as Supabase chat_messages

  U->>S: tape une question ou appuie sur le micro
  opt dictée vocale
    S->>MIC: listen(locale fr_FR / en_US / ar_MA)
    MIC-->>S: texte reconnu
  end
  S->>CH: load(barcode)
  CH->>SUP: SELECT messages
  SUP-->>CH: historique
  S->>RAG: chat(question, produit, maladie, historique)
  RAG->>KB: retrieve(OMS, ADA, DASH, ESC/EAS)
  KB-->>RAG: extraits + références
  RAG-->>S: réponse + sources (ou null si indisponible)
  S->>CH: save(barcode, message)
  CH->>SUP: INSERT message
  S-->>U: bulle de réponse + sources + disclaimer
"""

DIAGRAMS["SEQ_10_CarteMagasins"] = r"""
sequenceDiagram
  actor U as Utilisateur
  participant S as StoresMapScreen
  participant LOC as LocationService
  participant OSM as Overpass API
  participant NOM as Nominatim + Photon
  participant MAP as flutter_map

  U->>S: ouvre /stores-map
  S->>LOC: getPosition()
  LOC-->>S: Position ou défaut Casablanca
  S->>LOC: nearbyStores(me)
  par source principale
    LOC->>OSM: requête supermarchés (12 s)
    OSM-->>LOC: liste de magasins
  and source de repli
    LOC->>NOM: « supermarket » + un query par chaîne
    NOM-->>LOC: liste de magasins
  end
  LOC->>LOC: fusion, dédup (< 50 m), < 7 km, produits locaux d'abord
  alt au moins une source OK
    LOC-->>S: List~Store~ triée
    S->>MAP: markers + tuiles OSM
    S-->>U: carte + liste
  else toutes les sources échouent
    LOC-->>S: exception
    S-->>U: état d'erreur + bouton Retry
  end
"""

# ---------------------------------------------------------------------------
# 3. ANALYSE — activités et interaction globale
# ---------------------------------------------------------------------------

DIAGRAMS["ACTV_01_ScanScore"] = r"""
flowchart TB
  A([Début]) --> B[Ouvrir le scanner]
  B --> C{Code détecté ?}
  C -- non --> D[Erreur / saisie manuelle] --> B
  C -- oui --> E[Charger le produit]
  E --> F{Produit trouvé ?}
  F -- non --> G[Proposer la photo des ingrédients] --> H([Fin])
  F -- oui --> I[Score général = 0.6 nutrition + 0.3 additifs + 0.1 bio]
  I --> J[Score maladie = diabète / hypertension / cholestérol]
  J --> K{Critère maladie incompatible ?}
  K -- oui --> L[Bannière + source médicale affichée] --> M[Afficher la fiche produit]
  K -- non --> N{Seuils respectés ?}
  N -- oui --> M
  N -- non --> L
  M --> P[Sauvegarder dans SQLite local] --> Q([Fin])
"""

DIAGRAMS["ACTV_02_Authentification"] = r"""
flowchart TB
  A([Début]) --> B{Session Supabase existante ?}
  B -- oui --> C[Charger le profil + maladie + sync] --> Z([Home])
  B -- non --> D[Écran Login]
  D --> E{Nouveau compte ?}
  E -- oui --> F[Register] --> G[SignUp Supabase]
  G --> H{Confirm email activé ?}
  H -- oui --> I[SnackBar + retour Login] --> D
  H -- non --> J[Profile Setup : diabète / hypertension / cholestérol]
  J --> K[Save profile] --> Z
  E -- non --> L[Saisie email + mot de passe]
  L --> M{Valides ?}
  M -- non --> N[SnackBar erreur traduite] --> D
  M -- oui --> O[Login Supabase] --> C
"""

DIAGRAMS["ACTV_03_Synchronisation"] = r"""
flowchart TB
  A([Début]) --> B{Sync déjà en cours ?}
  B -- oui --> Z([Fin])
  B -- non --> C[Poser le garde _running]
  C --> D[Push scans pending]
  D --> E[Stocker remote_id + synced=1]
  E --> F[Supprimer scans distants marqués deleted]
  F --> G[Upsert favoris]
  G --> H[Appliquer favoris supprimés]
  H --> I[Tirer scans + favoris distants]
  I --> J{En ligne ?}
  J -- oui --> K[Insert or ignore en local]
  J -- non --> L[Garder pour la prochaine sync]
  K --> M[Lever le garde] --> Z
  L --> M
"""

DIAGRAMS["ACTV_04_PlanRepas"] = r"""
flowchart TB
  A([Début]) --> B[Générer un plan via le moteur RAG interne]
  B --> C[Vérifier chaque aliment avec checkDiseaseRules]
  C --> D{Critère maladie incompatible ?}
  D -- oui --> E{Tentatives < 3 ?}
  E -- oui --> F[Régénérer avec la raison et la source] --> C
  E -- non --> G[Bannière + plan signalé] --> Z([Fin])
  D -- non --> H{Valeurs dans ±5 % des targets ?}
  H -- non --> F
  H -- oui --> I[Afficher petit-déj / déjeuner / collation / dîner]
  I --> J{Enregistrer ?}
  J -- oui --> K[saveMealPlan] --> Z
  J -- non --> Z
"""

DIAGRAMS["IO_01_GlobalInteraction"] = r"""
flowchart TB
  A([Début]) --> B[ref : Authentification]
  B --> C{Connecté ?}
  C -- non --> D[ref : S'inscrire / Se connecter] --> B
  C -- oui --> E[ref : Scan, score général et score maladie]
  E --> F{Continue ?}
  F -- oui --> G[ref : Recherche locale / Gym / RAG / Map]
  G --> F
  F -- non --> H([Fin])
  E -.-> I[ref : Sync hors ligne]
"""

# ---------------------------------------------------------------------------
# 4. ANALYSE — classes de domaine et BCE
# ---------------------------------------------------------------------------

DIAGRAMS["CLS_01_ClassesDomaine"] = r"""
classDiagram
  class Product {
    +String barcode
    +String name
    +String brand
    +String ingredientsText
    +Nutriments nutriments
    +String nutriscoreGrade
    +List~String~ additivesTags
    +List~String~ labelsTags
    +List~String~ categoriesTags
    +isOrganic() bool
    +mainCategory() String
  }
  class Nutriments {
    +double energyKcal
    +double sugars
    +double carbohydrates
    +double glycemicIndex
    +double saturatedFat
    +double transFat
    +double salt
    +double sodium
    +double potassium
    +double fiber
    +double proteins
    +hasData() bool
  }
  class Additive {
    +String tag
    +Risk risk
    +Map names
  }
  class DiseaseRule {
    +String disease
    +List~String~ criteria
    +String sources
    +evaluate(product) int
  }
  class UserProfile {
    +String id
    +String name
    +String language
    +Set~Maladie~ maladies
    +Maladie maladieActive
    +GymProfile gym
    +hasDisease(maladie) bool
  }
  class GymProfile {
    +int age
    +String sex
    +double heightCm
    +double weightKg
    +double targetWeightKg
    +int activityLevel
    +String goal
  }
  class ScoreResult {
    +int general
    +int diseaseScore
    +int nutritionPart
    +int additivesPart
    +bool organic
    +bool estimated
    +List~Additive~ additives
    +List~ProfileNote~ notes
    +List~DiseaseRule~ rulesApplied
    +List~String~ sources
  }
  class ProfileNote {
    +NoteType type
    +NoteKind kind
    +int delta
    +String source
  }
  class FoodItem {
    +String name
    +double grams
    +double kcal
    +double protein
    +double carbs
    +double fat
    +String source
  }
  class MealPlan {
    +String title
    +int kcal
    +Map plan
  }
  class SavedProduct {
    +Product product
    +int score
    +DateTime date
    +bool isPhoto
  }
  Product "1" --> "1" Nutriments : nutriments
  Product "1" --> "0..*" Additive : additivesTags
  ScoreResult "1" --> "0..*" Additive : additives
  ScoreResult "1" --> "0..*" ProfileNote : notes
  ScoreResult "1" --> "0..*" DiseaseRule : rulesApplied
  UserProfile "1" --> "0..3" DiseaseRule : maladies choisies
  UserProfile "1" --> "0..1" GymProfile : gym
  GymProfile "1" --> "0..*" FoodItem : logs
  GymProfile "1" --> "0..*" MealPlan : plans
  Product "1" --> "1" ScoreResult : évalué en
  SavedProduct "1" --> "1" Product : copie locale
"""

DIAGRAMS["CLS_02_BCE"] = r"""
classDiagram
  class ScannerScreen {
    <<Boundary>>
    +scan()
  }
  class ProductScreen {
    <<Boundary>>
    +show(barcode)
  }
  class ProfileSetupScreen {
    <<Boundary>>
    +saveProfile()
  }
  class ScanController {
    <<Control>>
    +scan(barcode)
    +loadProduct(barcode)
  }
  class ScoreController {
    <<Control>>
    +computeScore(product, profile)
  }
  class SyncController {
    <<Control>>
    +sync()
  }
  class Product {
    <<Entity>>
    +barcode
  }
  class UserProfile {
    <<Entity>>
    +id
    +maladieActive
  }
  class DiseaseRule {
    <<Entity>>
    +disease
    +criteria
  }
  class ScoreResult {
    <<Entity>>
    +general
    +diseaseScore
  }
  ScannerScreen --> ScanController
  ProductScreen --> ScoreController
  ProfileSetupScreen --> UserProfile
  ScanController --> Product
  ScanController --> ScoreController
  ScoreController --> UserProfile
  ScoreController --> DiseaseRule
  ScoreController --> ScoreResult
  ScanController --> SyncController
"""

# ---------------------------------------------------------------------------
# 5. CONCEPTION — communication
# ---------------------------------------------------------------------------

DIAGRAMS["COM_01_EnregistrerScan"] = r"""
flowchart TB
  U["Utilisateur"] -->|"scan(barcode)"| S[":ScannerScreen"]
  S -->|"1. fetchProduct(code)"| API[":FoodApiService"]
  API -->|"1.1 Product"| S
  S -->|"2. score(product, profile)"| SC[":ScoreService"]
  SC -->|"2.1 apply(base, product, profile)"| PS[":PersonalScoreService"]
  PS -->|"2.1.1 ScoreResult maladie + sources"| SC
  SC -->|"2.2 ScoreResult"| S
  S -->|"3. addScan(product, score)"| ST[":StorageService"]
  ST -->|"3.1 INSERT scans (synced=0)"| DB[("scanwise.db")]
  ST -->|"3.2 sync()"| CL[":CloudSyncService"]
  CL -->|"3.2.1 INSERT distant"| SUP[("Supabase")]
"""

DIAGRAMS["COM_02_CalculerScore"] = r"""
flowchart TB
  S[":ProductScreen"] -->|"score(product, profile)"| SC[":ScoreService"]
  SC -->|"1. lookup(additivesTags)"| AD[":AdditiveService"]
  AD -->|"1.1 List~Additive~"| SC
  SC -->|"2. nutritionPoints(product)"| SC
  SC -->|"3. additivePoints(additives)"| SC
  SC -->|"4. apply(base, product, profile)"| PS[":PersonalScoreService"]
  PS -->|"4.1 rules(maladie)"| KB[("Base connaissances")]
  KB -->|"4.1.1 seuils + sources"| PS
  PS -->|"4.2 notes + score maladie"| SC
  SC -->|"ScoreResult"| S
"""

DIAGRAMS["COM_03_Synchronisation"] = r"""
flowchart TB
  ST[":StorageService"] -->|"1. sync(db, uid)"| CS[":CloudSyncService"]
  CS -->|"1.1 SELECT pending scans"| L[("SQLite local")]
  CS -->|"1.2 INSERT scans"| SUP[("Supabase")]
  SUP -->|"1.3 remote_id"| CS
  CS -->|"1.4 UPDATE synced=1"| L
  CS -->|"2. UPSERT favorites"| SUP
  CS -->|"3. DELETE marqués deleted"| SUP
  CS -->|"4. SELECT distants limit 200"| SUP
  CS -->|"5. INSERT OR IGNORE"| L
"""

# ---------------------------------------------------------------------------
# 6. CONCEPTION — classes et objets
# ---------------------------------------------------------------------------

DIAGRAMS["CLS_10_ConceptionModeles"] = r"""
classDiagram
  class Product {
    -String barcode
    -String name
    -String ingredientsText
    -Nutriments nutriments
    +fromApi(json, lang) Product$
    +toJson() Map
  }
  class Nutriments {
    -double sugars
    -double salt
    -double saturatedFat
    +fromApi(json) Nutriments$
  }
  class ScoreResult {
    -int general
    -int diseaseScore
    -List~ProfileNote~ notes
    +copyWith() ScoreResult
    +conflicts() List
  }
  class ProfileNote {
    -NoteType type
    -NoteKind kind
    -int delta
    +isConflict() bool
  }
  class DiseaseRule {
    -String disease
    -List~String~ criteria
    +evaluate(product) int
  }
  class UserProfile {
    -Set~Maladie~ maladies
    -Maladie maladieActive
    +toRow() Map
    +fromRow(row, email) UserProfile$
  }
  class SavedProduct {
    -Product product
    -int score
    -bool isPhoto
    +key() String
  }
  class FoodItem {
    -String name
    -double grams
    -String source
  }
  Product --> Nutriments
  Product --> ScoreResult
  ScoreResult --> ProfileNote
  ScoreResult --> DiseaseRule
  UserProfile --> DiseaseRule : maladie active
  UserProfile --> ScoreResult : profil courant
  SavedProduct --> Product
  FoodItem --> UserProfile : consommé par
"""

DIAGRAMS["CLS_11_ConceptionServices"] = r"""
classDiagram
  class SupabaseService {
    +init()$
    +client$
    +userId$
    +isConfigured$
  }
  class AuthService {
    -static instance
    +login() AuthError
    +register() AuthError
    +resetPassword()
    +logout()
  }
  class ProfileService {
    -UserProfile current
    +load()
    +save() bool
    +uploadAvatar(File)
  }
  class StorageService {
    -Database _db
    +addScan(product, score)
    +getHistory() List
    +toggleFavorite(barcode)
    +sync()
  }
  class CloudSyncService {
    -bool _running
    +sync(db, uid)$
  }
  class ScoreService {
    +score(product, profile) ScoreResult$
    +nutritionPoints(product) int$
    +estimateFromText(text) ScoreResult$
  }
  class PersonalScoreService {
    +apply(base, product, profile) ScoreResult$
    +checkDiseaseRules(text, profile) ScoreResult$
  }
  class AdditiveService {
    -Map cache
    +lookup(tag) Additive
    +findENumbers(text) List
  }
  class RagService {
    -KnowledgeBase base
    +answer(question, produit, maladie) String
    +explain(product) ProductInsight
    +generateMealPlan(targets) MealPlan
    +retrieve(query) List
  }
  class KnowledgeBase {
    +List~String~ sources
    +search(query) List
  }
  class FoodApiService {
    +fetchProduct(barcode) Product$
    +searchAlternatives(category) List$
  }
  class SettingsService {
    +ValueNotifier locale
    +ValueNotifier themeMode
    +ValueNotifier reduceMotion
  }
  AuthService --> SupabaseService
  ProfileService --> SupabaseService
  StorageService --> CloudSyncService
  CloudSyncService --> SupabaseService
  ScoreService --> PersonalScoreService
  ScoreService --> AdditiveService
  PersonalScoreService --> AdditiveService
  RagService --> KnowledgeBase
"""

DIAGRAMS["OBJ_01_Instantane"] = r"""
flowchart TB
  p["p : Product<br/>barcode = '3017620422003'<br/>name = 'Chocolat noir 70%'<br/>nutriscoreGrade = 'd'<br/>sugars = 45 g / 100 g<br/>salt = 0.4 g / 100 g"]
  n["n : Nutriments<br/>sugars = 45<br/>carbohydrates = 48<br/>saturatedFat = 22<br/>fiber = 10"]
  prof["prof : UserProfile<br/>language = 'fr'<br/>maladies = {diabète, hypertension}<br/>maladieActive = 'diabète'"]
  rule["rule : DiseaseRule<br/>disease = 'diabète'<br/>criteria = [sucres, glucides, IG, fibres]<br/>sources = [OMS, ADA]"]
  r["r : ScoreResult<br/>general = 52<br/>diseaseScore = 31<br/>sources = [OMS, ADA]<br/>rulesApplied = [rule]"]
  note["note : ProfileNote<br/>type = diabetesSugar<br/>kind = adjustment<br/>delta = -21"]
  a["a : Additive<br/>tag = 'en:e322'<br/>risk = limited"]
  p -->|"nutriments"| n
  p -->|"additivesTags"| a
  prof -->|"évalue avec"| rule
  rule -->|"produit"| r
  p -->|"évalué en"| r
  r -->|"notes"| note
  classDef obj fill:#FFFFFF,stroke:#141414,color:#141414;
  class p,n,prof,rule,r,note,a obj;
"""

# ---------------------------------------------------------------------------
# 7. CONCEPTION — états-transitions
# ---------------------------------------------------------------------------

DIAGRAMS["STA_01_Scan"] = r"""
stateDiagram-v2
  [*] --> Initial
  Initial --> Scanning : open /scanner
  Scanning --> ProductFound : code détecté
  Scanning --> ManualEntry : saisie manuelle
  ManualEntry --> ProductFound : code valide
  ProductFound --> Loading : fetchProduct()
  Loading --> Analyzing : produit ou cache trouvé
  Loading --> NotFound : null
  NotFound --> PhotoMode : photographier
  PhotoMode --> Analyzing : OCR + estimation
  Analyzing --> Scored : ScoreResult prêt
  Scored --> DiseaseAlert : critère maladie dépassé
  DiseaseAlert --> Saved : source affichée
  Scored --> Saved : addScan()
  Saved --> [*]
  Scanning --> Error : caméra refusée
  Error --> Scanning : retry
"""

DIAGRAMS["STA_02_Sync"] = r"""
stateDiagram-v2
  [*] --> LocalSaved
  LocalSaved --> Pending : synced = 0
  Pending --> Pushing : sync() démarre
  Pushing --> Synced : push OK + remote_id
  Pushing --> Failed : hors ligne / erreur
  Failed --> Pending : prochaine sync
  Synced --> Pulling : récupération distante
  Pulling --> UpToDate : INSERT OR IGNORE
  UpToDate --> [*]
"""

DIAGRAMS["STA_03_Auth"] = r"""
stateDiagram-v2
  [*] --> Anonymous
  Anonymous --> Registering : register()
  Registering --> ProfileSetup : signUp OK
  ProfileSetup --> Authenticated : maladie sauvegardée
  Anonymous --> LoggingIn : login()
  LoggingIn --> Authenticated : session OK
  LoggingIn --> Anonymous : identifiants erronés
  Authenticated --> Anonymous : logout()
  Authenticated --> [*]
"""

# ---------------------------------------------------------------------------
# 8. CONCEPTION — architecture
# ---------------------------------------------------------------------------

DIAGRAMS["PAT_01_Patterns"] = r"""
classDiagram
  class Singleton {
    <<pattern>>
    -static instance
    +instance() Self
  }
  class Facade {
    <<pattern>>
    +interface unique()
  }
  class Strategy {
    <<pattern>>
    +execute()
  }
  class Repository {
    <<pattern>>
    +save()
    +find()
  }
  class Observer {
    <<pattern>>
    +notify()
  }
  class AuthService
  class StorageService
  class SettingsService
  class RagService
  class PersonalScoreService
  AuthService --|> Singleton
  StorageService --|> Singleton
  SettingsService --|> Singleton
  RagService --|> Facade
  PersonalScoreService --|> Strategy
  StorageService --|> Repository
  SettingsService --|> Observer
"""

DIAGRAMS["CMP_01_Composants"] = r"""
flowchart TB
  subgraph UI["<<component>> Couche Présentation"]
    S1[ScannerScreen]
    S2[ProductScreen]
    S3[GymScreen]
    S4[ChatScreen]
  end
  subgraph CTRL["<<component>> Contrôleurs / Services"]
    C1[ScoreService]
    C2[PersonalScoreService]
    C3[RagService]
    C4[StorageService]
    C5[LocationService]
  end
  subgraph DATA["<<component>> Données"]
    D1[("SQLite scanwise.db")]
    D2[("Supabase Postgres + Auth + Storage")]
    D3[("Base connaissances OMS/ADA/DASH/ESC")]
  end
  subgraph EXT["<<component>> Services externes"]
    E1[Open Food Facts + produits locaux]
    E2[Serveur RAG interne open source]
    E3[Overpass / OSM]
  end
  UI --> CTRL
  CTRL --> DATA
  CTRL --> EXT
"""

DIAGRAMS["DEP_01_Deploiement"] = r"""
flowchart LR
  subgraph PHONE["<<device>> Téléphone Android / iOS"]
    APP["<<artifact>> app-release.apk / .ipa<br/>Flutter engine + UI + ScoreService"]
    SQL[("<<artifact>> scanwise.db<br/>SQLite local")]
    CAM["Caméra / GPS / gyroscope / micro"]
    APP --> SQL
    APP --> CAM
  end
  subgraph CLOUD["<<device>> Supabase Cloud"]
    API["Postgres + Auth + Storage<br/>RLS par utilisateur"]
  end
  subgraph RAGCLOUD["<<device>> Serveur RAG interne hébergé par l'équipe"]
    RAG["Modèle open source<br/>génère à partir de la base validée"]
    KB[("Base connaissances<br/>OMS · ADA · DASH · ESC/EAS")]
    RAG --> KB
  end
  subgraph EXTERN["<<device>> Internet / APIs publiques"]
    OFF[Open Food Facts]
    OSM[OpenStreetMap / Overpass]
  end
  APP -->|"HTTPS"| API
  APP -->|"HTTPS"| OFF
  APP -->|"HTTPS"| RAG
  APP -->|"HTTPS"| OSM
"""

DIAGRAMS["PKG_01_Packages"] = r"""
flowchart TB
  subgraph P1["<<Layer>> Présentation"]
    A1[lib/screens]
    A2[lib/widgets]
    A3[lib/widgets/effects]
  end
  subgraph P2["<<Layer>> Contrôle / Application"]
    B1[routes.dart]
    B2[services/score_service.dart]
    B3[services/personal_score_service.dart]
    B4[services/rag_service.dart · cible]
  end
  subgraph P3["<<Layer>> Métier / Domaine"]
    C1[lib/models]
    C2[lib/l10n]
  end
  subgraph P4["<<Layer>> Infrastructure"]
    D1[services/storage_service.dart]
    D2[services/cloud_sync_service.dart]
    D3[services/food_api_service.dart]
    D4[supabase/schema.sql]
    D5[assets/data/*.json]
    D6[assets/knowledge/* · cible]
  end
  P1 --> P2
  P2 --> P3
  P2 --> P4
"""

# ---------------------------------------------------------------------------
# 9. DIAGRAMMES SUPPLÉMENTAIRES
# ---------------------------------------------------------------------------

DIAGRAMS["FLOW_01_Navigation"] = r"""
flowchart LR
  SPLASH["/ Splash"] --> LOGIN["/login"]
  SPLASH --> HOME["/home"]
  LOGIN --> REG["/register"]
  REG --> SETUP["/profile-setup : maladie"]
  SETUP --> HOME
  LOGIN --> HOME
  HOME --> SCAN["/scanner"]
  HOME --> FOOD["/food-search"]
  HOME --> GYM["/gym"]
  HOME --> HIST["/history"]
  HOME --> FAV["/favorites"]
  HOME --> MAP["/stores-map"]
  HOME --> SETTINGS["/settings"]
  SCAN --> PRODUCT["/product"]
  SCAN --> PHOTO["/ingredient-photo"]
  PRODUCT --> CHAT["/chat RAG"]
  PRODUCT --> PRODUCT
  GYM --> GYMPROF["/gym-profile"]
  GYM --> MEAL["/meal-plan"]
  SETTINGS --> SETUP
  SETTINGS --> SETTINGS
"""

DIAGRAMS["ERD_01_Supabase"] = r"""
erDiagram
  AUTH_USERS ||--|| PROFILES : "id"
  PROFILES ||--o{ SCANS : "user_id"
  PROFILES ||--o{ FAVORITES : "user_id"
  PROFILES ||--o{ CHAT_MESSAGES : "user_id"
  PROFILES ||--o{ MEAL_PLANS : "user_id"
  PROFILES ||--o{ WEIGHT_LOGS : "user_id"
  PROFILES ||--o{ FOOD_LOGS : "user_id"
  PROFILES ||--o{ HEALTH_CONDITIONS : "user_id"
  PROFILES {
    uuid id PK
    text full_name
    text language
    boolean diabetic
    boolean hypertension
    boolean high_cholesterol
    int age
    text sex
    numeric height_cm
    numeric weight_kg
    numeric target_weight_kg
    int activity_level
    text goal
  }
  HEALTH_CONDITIONS {
    uuid id PK
    uuid user_id FK
    text code
    text source
  }
  SCANS {
    uuid id PK
    uuid user_id FK
    text barcode
    text product_name
    text source
    int general_score
    int disease_score
    timestamptz created_at
  }
  FAVORITES {
    uuid id PK
    uuid user_id FK
    text barcode
    int score
  }
  CHAT_MESSAGES {
    uuid id PK
    uuid user_id FK
    text barcode
    text role
    text content
    text sources
  }
  MEAL_PLANS {
    uuid id PK
    uuid user_id FK
    text title
    int kcal
    jsonb plan
  }
  WEIGHT_LOGS {
    uuid id PK
    uuid user_id FK
    numeric weight_kg
    date logged_on
  }
  FOOD_LOGS {
    uuid id PK
    uuid user_id FK
    text food_name
    numeric grams
    numeric kcal
    numeric source
  }
"""

DIAGRAMS["ERD_02_SQLite"] = r"""
erDiagram
  SCANS {
    integer local_id PK
    text user_id
    text remote_id
    text barcode
    text product_name
    text source
    integer general_score
    integer disease_score
    text product_json
    integer synced
    integer deleted
    integer created_at
  }
  FAVORITES {
    text user_id PK
    text barcode PK
    text product_name
    integer score
    text product_json
    integer synced
    integer deleted
  }
  SCANS }o--o{ FAVORITES : "même utilisateur et barcode (logique)"
"""

DIAGRAMS["TIME_01_RAG_Sources"] = r"""
timeline
  title Génération RAG sourcée, sans API généraliste
  section Récupération
    t0 : question ou produit reçu
    t1 : recherche dans la base validée : OMS, ADA, DASH, ESC/EAS
    t2 : extraits pertinents sélectionnés
  section Génération
    t3 : modèle open source hébergé rédige à partir des extraits seulement
    t4 : réponse renvoyée avec citations
    t5 : base indisponible : sources indisponibles, aucun score modifié
"""

DIAGRAMS["FLOW_02_FormuleScore"] = r"""
flowchart TB
  A([Produit alimentaire]) --> E[Nutri-Score A=100 B=80 C=55 D=30 E=10]
  E --> F{Sans lettre ?}
  F -- oui --> G[100 − sucre − gras sat. − sel − kcal + fibres + protéines + fruits]
  F -- non --> H[Score nutrition]
  G --> H
  H --> I[Additifs : pire = 100 / 75 / 40 / 0]
  I --> J{Risque élevé ?}
  J -- oui --> K[Plafond total à 49]
  J -- non --> L[Bio = 100 ou 0]
  K --> L
  L --> M[score = 0.6 N + 0.3 A + 0.1 O]
  M --> N[Score général 0–100]
  N --> O{Maladie choisie ?}
  O -- diabète --> P[Sucres, glucides, IG, fibres<br/>OMS + ADA]
  O -- hypertension --> Q[Sel, sodium, potassium<br/>OMS + DASH]
  O -- cholestérol --> R[Gras saturés, gras trans, fibres<br/>ESC/EAS]
  P --> S([Score adapté à la maladie])
  Q --> S
  R --> S
"""


def render_one(name: str, source: str) -> tuple[bool, str]:
    folder = ROOT / FOLDERS[name]
    folder.mkdir(parents=True, exist_ok=True)
    mmd_path = folder / f"{name}.mmd"
    png_path = folder / f"{name}.png"
    mmd_path.write_text(source.strip() + "\n", encoding="utf-8")
    cmd = [
        str(MMDC),
        "-i",
        str(mmd_path),
        "-o",
        str(png_path),
        "-p",
        str(ROOT / "puppeteer-config.json"),
        "-c",
        str(ROOT / "mermaid-config.json"),
        "-b",
        "white",
        "-s",
        "2",
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        return False, result.stderr.strip() or result.stdout.strip()
    return True, str(png_path)


def main() -> int:
    only = sys.argv[1:] or None
    failed: list[str] = []
    rendered = 0
    for name, source in DIAGRAMS.items():
        if only and not any(part in name for part in only):
            continue
        rendered += 1
        ok, message = render_one(name, source)
        print(("OK   " if ok else "FAIL ") + name + (" -> " + message if not ok else ""))
        if not ok:
            failed.append(name)
    print(
        f"\n{len(DIAGRAMS)} sources, {rendered} sélectionnés, "
        f"{rendered - len(failed)} rendus, {len(failed)} échecs."
    )
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
