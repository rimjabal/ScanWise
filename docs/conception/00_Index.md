# ScanWise — Dossier de conception orientée objet (COO)

**© 2026 · Rim Jabal · Jaabouk Yassine**  
Projet : `C:\flutter_exam` · Package Dart : `scanwise` · Dossier : `docs/conception`

---

## 0. Nouveau cadrage intégré aux diagrammes

> **Important :** ce nouveau cadrage est appliqué **uniquement aux diagrammes**.  
> Le code Flutter réel (`lib/`, `supabase/`, `pubspec.yaml`) n'est **pas modifié**.

L'application ciblée par les diagrammes répond à un besoin précis : aider un patient devant une étiquette à choisir un produit selon **une maladie chronique**, avec des explications appuyées sur des sources reconnues et des alternatives adaptées au contexte marocain.

### Les trois seules maladies prises en compte

| Maladie | Critères nutritionnels principaux | Recommandations de référence |
|---|---|---|
| **Diabète de type 2** | Sucres, glucides, index glycémique, fibres | OMS, American Diabetes Association (ADA) |
| **Hypertension artérielle** | Sel et sodium, potassium | OMS, régime DASH |
| **Hypercholestérolémie** | Graisses saturées, graisses trans, fibres | Sociétés européennes de cardiologie et d'athérosclérose (ESC/EAS) |

### Partie intelligente

- Pas de modèle généraliste accessible par API.
- **Moteur RAG interne** : modèle open source hébergé par l'équipe.
- Le modèle rédige **uniquement** à partir d'une base de connaissances nutritionnelles validée.
- Chaque réponse est accompagnée de ses sources (OMS, ADA, DASH, ESC/EAS).
- Interface en **français, anglais et arabe** (RTL), avec aliments et produits locaux marocains.

---

## 1. Arborescence des dossiers

```text
docs/conception/
├── EMSI COO.pdf                        ← document du professeur (Pr. Omar EL BEGGAR)
├── 00_Index.md                         ← ce fichier
├── 01_Definition_Besoins.md
├── 02_Analyse.md
├── 03_Conception.md
├── 04_Diagrammes_Supplementaires.md
├── 05_Galerie_PNG.md
├── 06_Checklist_Diagrammes.md          ← checklist des 42 diagrammes
├── 07_Soutenance_Plan_Prof.md          ← 15 diagrammes clés à projeter, ordre exact du cours
├── ScanWise_COO.pdf                    ← le dossier complet (42 diagrammes)
├── ScanWise_COO_Format_Cours.pdf       ← LA VERSION À MONTRER (26 diagrammes UML, style EMSI)
├── generate_diagrams.py                ← rendu Mermaid des 42 diagrammes
├── generate_coo_style.py               ← rendu UML des 29 diagrammes (dont toutes les séquences et activités)
├── build_pdf.py / build_course_pdf.py  ← assemblage des deux PDF
├── coo_svg.py · diagrams_a.py · diagrams_b.py
├── mermaid-config.json
├── puppeteer-config.json
│
├── coo_style/                          ← 29 diagrammes UML (.svg + .png) format cours
├── 01_Definition_Besoins/              ← 7 diagrammes (.mmd + .png)
├── 02_Analyse_Sequences/               ← 10 diagrammes (.mmd + .png)
├── 03_Analyse_Activites_Interaction/   ← 5 diagrammes (.mmd + .png)
├── 04_Analyse_Classes_Domaine/         ← 2 diagrammes (.mmd + .png)
├── 05_Conception_Communication/        ← 3 diagrammes (.mmd + .png)
├── 06_Conception_Classes_Objets/       ← 3 diagrammes (.mmd + .png)
├── 07_Conception_Etats_Transitions/    ← 3 diagrammes (.mmd + .png)
├── 08_Conception_Architecture/         ← 4 diagrammes (.mmd + .png)
└── 09_Diagrammes_Supplementaires/      ← 5 diagrammes (.mmd + .png)
```

**42 diagrammes au total.** Chaque dossier contient le `.mmd` éditable et le `.png` correspondant.

### Deux rendus, deux usages

| Fichier | Contenu | Usage |
|---|---|---|
| **`ScanWise_COO_Format_Cours.pdf`** | 26 diagrammes redessinés en **UML standard** (acteurs bonhommes, ellipses, classes à compartiments, lifelines, stéréotypes), fond blanc, traits noirs, bleu-gris, Arial — comme le support `EMSI COO.pdf`. Contient **les 10 séquences et les 5 activités/interaction**. | **À montrer en séance d’encadrement** |
| `ScanWise_COO.pdf` | Les 42 diagrammes Mermaid, avec légendes | Dossier complet à rendre / annexes |
| `EMSI COO.pdf` | Support du professeur | Référence uniquement |

Pour régénérer le format cours :

```bash
python docs\conception\generate_coo_style.py
python docs\conception\build_course_pdf.py
```

---

## 2. Inventaire des diagrammes

### 01_Definition_Besoins

| Diagramme | PNG |
|---|---|
| Acteurs | [ACT_00_Acteurs](01_Definition_Besoins/ACT_00_Acteurs.png) |
| Contexte statique | [CTX_01_ContexteStatique](01_Definition_Besoins/CTX_01_ContexteStatique.png) |
| Cas d'utilisation — vue globale | [UC_00_VueGlobale](01_Definition_Besoins/UC_00_VueGlobale.png) |
| Cas — compte & maladie | [UC_01_AuthProfil](01_Definition_Besoins/UC_01_AuthProfil.png) |
| Cas — scan & score maladie | [UC_02_ScanScore](01_Definition_Besoins/UC_02_ScanScore.png) |
| Cas — food & gym | [UC_03_FoodGym](01_Definition_Besoins/UC_03_FoodGym.png) |
| Cas — RAG & services | [UC_04_AI_Services](01_Definition_Besoins/UC_04_AI_Services.png) |

### 02_Analyse_Sequences

| Diagramme | PNG |
|---|---|
| Authentification | [SEQ_01_Auth](02_Analyse_Sequences/SEQ_01_Auth.png) |
| Scan produit | [SEQ_02_ScanProduit](02_Analyse_Sequences/SEQ_02_ScanProduit.png) |
| Score personnalisé maladie | [SEQ_03_ScorePersonnalise](02_Analyse_Sequences/SEQ_03_ScorePersonnalise.png) |
| Photo & OCR | [SEQ_04_PhotoOCR](02_Analyse_Sequences/SEQ_04_PhotoOCR.png) |
| Recherche aliment | [SEQ_05_RechercheAliment](02_Analyse_Sequences/SEQ_05_RechercheAliment.png) |
| Calcul Gym | [SEQ_06_CalculGym](02_Analyse_Sequences/SEQ_06_CalculGym.png) |
| Plan de repas | [SEQ_07_PlanRepas](02_Analyse_Sequences/SEQ_07_PlanRepas.png) |
| Synchronisation | [SEQ_08_SyncHorsLigne](02_Analyse_Sequences/SEQ_08_SyncHorsLigne.png) |
| Chat RAG | [SEQ_09_ChatIA](02_Analyse_Sequences/SEQ_09_ChatIA.png) |
| Carte des magasins | [SEQ_10_CarteMagasins](02_Analyse_Sequences/SEQ_10_CarteMagasins.png) |

### 03_Analyse_Activites_Interaction

| Diagramme | PNG |
|---|---|
| Activité — scan & score | [ACTV_01_ScanScore](03_Analyse_Activites_Interaction/ACTV_01_ScanScore.png) |
| Activité — authentification | [ACTV_02_Authentification](03_Analyse_Activites_Interaction/ACTV_02_Authentification.png) |
| Activité — synchronisation | [ACTV_03_Synchronisation](03_Analyse_Activites_Interaction/ACTV_03_Synchronisation.png) |
| Activité — plan de repas sûr | [ACTV_04_PlanRepas](03_Analyse_Activites_Interaction/ACTV_04_PlanRepas.png) |
| Interaction globale | [IO_01_GlobalInteraction](03_Analyse_Activites_Interaction/IO_01_GlobalInteraction.png) |

### 04_Analyse_Classes_Domaine

| Diagramme | PNG |
|---|---|
| Classes de domaine | [CLS_01_ClassesDomaine](04_Analyse_Classes_Domaine/CLS_01_ClassesDomaine.png) |
| Classes BCE | [CLS_02_BCE](04_Analyse_Classes_Domaine/CLS_02_BCE.png) |

### 05_Conception_Communication

| Diagramme | PNG |
|---|---|
| Enregistrer un scan | [COM_01_EnregistrerScan](05_Conception_Communication/COM_01_EnregistrerScan.png) |
| Calculer le score | [COM_02_CalculerScore](05_Conception_Communication/COM_02_CalculerScore.png) |
| Synchronisation | [COM_03_Synchronisation](05_Conception_Communication/COM_03_Synchronisation.png) |

### 06_Conception_Classes_Objets

| Diagramme | PNG |
|---|---|
| Classes — modèles | [CLS_10_ConceptionModeles](06_Conception_Classes_Objets/CLS_10_ConceptionModeles.png) |
| Classes — services | [CLS_11_ConceptionServices](06_Conception_Classes_Objets/CLS_11_ConceptionServices.png) |
| Diagramme d'objets | [OBJ_01_Instantane](06_Conception_Classes_Objets/OBJ_01_Instantane.png) |

### 07_Conception_Etats_Transitions

| Diagramme | PNG |
|---|---|
| États — scan | [STA_01_Scan](07_Conception_Etats_Transitions/STA_01_Scan.png) |
| États — synchronisation | [STA_02_Sync](07_Conception_Etats_Transitions/STA_02_Sync.png) |
| États — authentification | [STA_03_Auth](07_Conception_Etats_Transitions/STA_03_Auth.png) |

### 08_Conception_Architecture

| Diagramme | PNG |
|---|---|
| Design patterns | [PAT_01_Patterns](08_Conception_Architecture/PAT_01_Patterns.png) |
| Composants | [CMP_01_Composants](08_Conception_Architecture/CMP_01_Composants.png) |
| Déploiement | [DEP_01_Deploiement](08_Conception_Architecture/DEP_01_Deploiement.png) |
| Packages / couches | [PKG_01_Packages](08_Conception_Architecture/PKG_01_Packages.png) |

### 09_Diagrammes_Supplementaires

| Diagramme | PNG |
|---|---|
| Navigation Flutter | [FLOW_01_Navigation](09_Diagrammes_Supplementaires/FLOW_01_Navigation.png) |
| ERD Supabase | [ERD_01_Supabase](09_Diagrammes_Supplementaires/ERD_01_Supabase.png) |
| ERD SQLite | [ERD_02_SQLite](09_Diagrammes_Supplementaires/ERD_02_SQLite.png) |
| Temps — génération RAG sourcée | [TIME_01_RAG_Sources](09_Diagrammes_Supplementaires/TIME_01_RAG_Sources.png) |
| Décision — formule du score | [FLOW_02_FormuleScore](09_Diagrammes_Supplementaires/FLOW_02_FormuleScore.png) |

---

## 3. Régénération

```bash
cd C:\flutter_exam\docs\conception
python generate_diagrams.py
```

Pour un seul diagramme :

```bash
python generate_diagrams.py SEQ_03
```

Le script utilise `@mermaid-js/mermaid-cli`, Chrome (`puppeteer-config.json`) et le thème neutre (`mermaid-config.json`).

---

## 4. Note sur les notations

Mermaid ne possède pas de diagramme natif de **cas d'utilisation**, de **composant**, de **déploiement**, de **package** ni de **communication**. Ces vues sont donc représentées avec des `flowchart` / `classDiagram` Mermaid utilisant les stéréotypes `<<include>>`, `<<extend>>`, `<<component>>`, `<<device>>`, `<<Layer>>` et des messages numérotés (`1.`, `1.1.`). La sémantique UML est respectée ; seule la notation graphique est adaptée.

---

## 5. Liens utiles

- [Soutenance — plan exact du professeur](07_Soutenance_Plan_Prof.md) ← **à projeter en priorité**
- [Checklist des diagrammes](06_Checklist_Diagrammes.md)
- [Galerie des 42 PNG](05_Galerie_PNG.md)
- [Définition des besoins](01_Definition_Besoins.md)
- [Analyse](02_Analyse.md)
- [Conception](03_Conception.md)
- [Diagrammes supplémentaires](04_Diagrammes_Supplementaires.md)
