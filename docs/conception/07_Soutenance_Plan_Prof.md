# 7. Soutenance — plan exact du professeur

Source : [`EMSI COO.pdf`](EMSI%20COO.pdf) — Pr. Omar EL BEGGAR, *Conception Orientée Objet*, 3ᵉ année Ingénierie Informatique et Réseaux.  
Projet présenté : **ScanWise**. Cadrage des diagrammes : **3 maladies** + **moteur RAG interne** (code Flutter inchangé).

> Ce document ne remplace pas le dossier : il dit **quoi projeter, dans quel ordre, et quoi dire**. Les 42 diagrammes restent disponibles en annexe.

> 🎨 **Format cours appliqué** : les 15 diagrammes ci-dessous ont été redessinés en **UML standard** avec le style du support du professeur (blanc/noir, bleu-gris, Arial). Ils sont dans [`coo_style/`](coo_style/) et assemblés dans [`ScanWise_COO_Format_Cours.pdf`](ScanWise_COO_Format_Cours.pdf). **C’est ce PDF qu’il faut montrer en séance d’encadrement.**
>
> 📌 Le PDF cours contient aussi **les 11 diagrammes demandés en plus** : `SEQ_01`, `SEQ_04`–`SEQ_10` et `ACTV_02`–`ACTV_04` (soit **26 diagrammes** au total, dont les 10 séquences et les 5 activités/interaction). Ces 11 sont disponibles pour répondre aux questions, mais **ne sont pas à projeter** dans l’ordre ci-dessous.

---

## Ce qui change par rapport à ma liste précédente

Le PDF contient une **« Mise en œuvre d’UML »** (page 6) qui impose deux diagrammes que je n’avais pas mis dans le noyau dur :

| Ajout | Raison exacte dans le PDF |
|---|---|
| `CTX_01_ContexteStatique` | Étape 3 : *« Associer les exigences aux acteurs (Diagramme de contexte statique) »* |
| `PKG_01_Packages` | Étape 6.3 : *« Réaliser le diagramme d’objets et de package »* |

**Total à projeter : 15 diagrammes.** Le reste reste en annexe.

---

## 1. Développement linéaire / itératif et cycles de vie logiciel

*Pas de PNG — une diapositive de texte suffit.*

- **Linéaire** (cascade, V) : phases ordonnées, sans retour en arrière → risques élevés, identification tardive des problèmes, preuve tardive.
- **Itératif / incrémental** (retenu pour ScanWise) : risques évalués avant, chaque itération produit un incrément, test et intégration continus.
- À chaque itération on refait : **spécification → conception → implémentation → test**.

| Itération | Incrément ScanWise | Risque maîtrisé |
|---|---|---|
| I0 | Socle : authentification + profil (3 maladies) | Compte et données personnelles |
| I1 | Scan code-barres + score général + score maladie | Fiabilité du score |
| I2 | Food, Gym, plan de repas, explications RAG | Adéquation nutritionnelle |
| I3 | Synchronisation hors ligne + carte + multilingue | Perte de données, couverture terrain |

---

## 2. Processus de développement logiciel

*Pas de PNG — relier le cours au dossier.*

**Processus = démarche + langage** (ici : démarche COO itérative + langage UML 2.5.1).

| Activité | Produit | Pré-condition | Post-condition |
|---|---|---|---|
| Recenser les exigences | Tableau R1–R30 | Cahier des charges | Exigences validées |
| Analyser un cas d’utilisation | Scénario + séquence boîte noire | Exigences affectées | Flux nominal/variantes/exceptions connus |
| Concevoir | Contrats, classes, communication | Classes de domaine | Responsabilités attribuées |
| Implémenter | Code Dart | Diagrammes de conception | Incrément testable |

Détails : [`01_Definition_Besoins.md`](01_Definition_Besoins.md), [`02_Analyse.md`](02_Analyse.md), [`03_Conception.md`](03_Conception.md).

---

## 3. Rappel UML et sa mise en œuvre

*Pas de PNG — un petit tableau des notations utilisées.*

| Notation du cours | Traduction dans nos PNG |
|---|---|
| `<<include>>`, `<<extend>>`, `<<primary>>` | `flowchart` Mermaid avec arêtes stéréotypées |
| `<<component>>`, `<<device>>`, `<<artifact>>` | `flowchart` avec sous-graphes stéréotypés |
| `<<Layer>>` | `flowchart` pour le diagramme de packages |
| Messages numérotés `1.`, `1.1.` | Arêtes de communication étiquetées |
| 14 diagrammes UML | 11 utilisés ici ; tous ne sont pas obligatoires (PDF : *« ce n’est pas nécessaire d’appliquer tous les 14 diagrammes »*) |

---

## 4. Phase de définition des besoins

### 4.1. Recensement des exigences et acteurs

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 1 | [ACT_00_Acteurs](01_Definition_Besoins/ACT_00_Acteurs.png) | « Voici le périmètre : utilisateur principal, puis moteur RAG interne, base validée, Supabase, OFF, OSM et l’appareil. » |
| 2 | [CTX_01_ContexteStatique](01_Definition_Besoins/CTX_01_ContexteStatique.png) | « On associe les exigences R1–R30 aux acteurs : l’utilisateur porte le besoin, les services externes sont secondaires. » |

### 4.2. Diagramme de cas d’utilisation et description sommaire

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 3 | [UC_00_VueGlobale](01_Definition_Besoins/UC_00_VueGlobale.png) | « L’application offre 12 services ; le cœur est le bloc scan → score général → score maladie. » |

**Description sommaire** (texte, pas de PNG) : tableau de [`01_Definition_Besoins.md` § 1.5](01_Definition_Besoins.md) — déclencheur, enchaînement, terminaison.

---

## 5. Phase d’analyse

### 5.1. Scénarii de déroulement des cas d’utilisation

*Texte seulement* : [`02_Analyse.md` § 2.1](02_Analyse.md). Présenter **UC-01** avec nominal, variantes A1–A3 et exceptions E1–E3.

### 5.2. Diagramme de séquence système

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 4 | [SEQ_02_ScanProduit](02_Analyse_Sequences/SEQ_02_ScanProduit.png) | « Le scénario boîte noire : caméra → produit → deux scores → sauvegarde locale, avec repli hors ligne. » |
| 5 | [SEQ_03_ScorePersonnalise](02_Analyse_Sequences/SEQ_03_ScorePersonnalise.png) | « C’est ici que la maladie change le résultat : diabète, hypertension ou cholestérol, avec OMS/ADA/DASH/ESC. » |

### 5.3. Diagrammes d’activité et global d’interaction

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 6 | [ACTV_01_ScanScore](03_Analyse_Activites_Interaction/ACTV_01_ScanScore.png) | « Toutes les décisions du scan, jusqu’à la bannière source quand un critère est dépassé. » |
| 7 | [IO_01_GlobalInteraction](03_Analyse_Activites_Interaction/IO_01_GlobalInteraction.png) | « Vue macro exigée par le cours : auth → scan → autres services → synchronisation. » |

### 5.4. Diagramme de classes de domaine

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 8 | [CLS_01_ClassesDomaine](04_Analyse_Classes_Domaine/CLS_01_ClassesDomaine.png) | `DiseaseRule` porte les 3 maladies et leurs références ; `ScoreResult` porte `diseaseScore` et `sources`. |

---

## 6. Phase de conception

### 6.1. Diagrammes de composants et de déploiement

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 9 | [CMP_01_Composants](08_Conception_Architecture/CMP_01_Composants.png) | « Découpage en UI / services / données / externes, avec le serveur RAG comme composant à part. » |
| 10 | [DEP_01_Deploiement](08_Conception_Architecture/DEP_01_Deploiement.png) | « Le RAG tourne sur un serveur hébergé par l’équipe, pas chez un fournisseur d’API généraliste. » |

### 6.2. Diagrammes d’états de transition et Objet (et package)

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 11 | [STA_01_Scan](07_Conception_Etats_Transitions/STA_01_Scan.png) | « Cycle de vie du scan, avec l’état `DiseaseAlert` quand un seuil est dépassé. » |
| 12 | [OBJ_01_Instantane](06_Conception_Classes_Objets/OBJ_01_Instantane.png) | « Exemple concret : chocolat noir, patient diabétique, score 31, source OMS/ADA. » |
| 13 | [PKG_01_Packages](08_Conception_Architecture/PKG_01_Packages.png) | « Les couches et leurs dépendances : présentation → contrôle → domaine → infrastructure. » |

### 6.3. Contrats d’opérations et GRASP

*Texte seulement* : [`03_Conception.md` § 3.1](03_Conception.md) et § 3.2.

Contrats à présenter : `scanProduct`, `computeScore`, `applyDiseaseRules`.  
GRASP à citer : **Expert**, **Créateur**, **Contrôleur**, **Faible couplage**, **Indirection**.

### 6.4. Diagramme de communication

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 14 | [COM_02_CalculerScore](05_Conception_Communication/COM_02_CalculerScore.png) | « Messages numérotés : `ScoreService` délègue au `PersonalScoreService`, qui interroge la base validée. » |

### 6.5. Design patterns

| Ordre | Diagramme | Ce qu’on dit en 1 phrase |
|---|---|---|
| 15 | [PAT_01_Patterns](08_Conception_Architecture/PAT_01_Patterns.png) | « Singleton, Facade, Strategy, Repository, Observer : chaque pattern justifie un choix de code. » |

---

## Checklist à cocher avant de projeter

- [x] 1. ACT_00_Acteurs
- [x] 2. CTX_01_ContexteStatique *(imposé par la mise en œuvre UML, page 6)*
- [x] 3. UC_00_VueGlobale
- [x] 4. SEQ_02_ScanProduit
- [x] 5. SEQ_03_ScorePersonnalise
- [x] 6. ACTV_01_ScanScore
- [x] 7. IO_01_GlobalInteraction
- [x] 8. CLS_01_ClassesDomaine
- [x] 9. CMP_01_Composants
- [x] 10. DEP_01_Deploiement
- [x] 11. STA_01_Scan
- [x] 12. OBJ_01_Instantane
- [x] 13. PKG_01_Packages *(imposé par la mise en œuvre UML, page 6)*
- [x] 14. COM_02_CalculerScore
- [x] 15. PAT_01_Patterns

## À garder en annexe uniquement

`UC_01`, `UC_02`, `UC_03`, `UC_04`, `CLS_02_BCE`, `CLS_10`, `CLS_11`, `COM_01`, `COM_03`, `STA_02`, `STA_03`, `ERD_01`, `ERD_02`, `FLOW_01_Navigation`, `FLOW_02_FormuleScore`, `TIME_01_RAG_Sources` — soit **16 diagrammes** non projetés et absents du PDF cours (ils restent en Mermaid dans `ScanWise_COO.pdf`).

Les **11 séquences/activités supplémentaires** (`SEQ_01`, `SEQ_04`–`SEQ_10`, `ACTV_02`–`ACTV_04`) sont elles aussi en format cours dans `ScanWise_COO_Format_Cours.pdf`, mais **non projetées** : sers-t’en seulement si le prof demande un scénario précis.

---

## Ordre de projection résumé

```text
Acteurs → Contexte → Cas globaux → Cas scan/score
→ Séquence scan → Séquence score maladie
→ Activité → Interaction globale → Classes domaine
→ Composants → Déploiement
→ États → Objet → Packages
→ Communication → Patterns
→ Formule score → (RAG sources)
```

La phrase d’intro à réciter :

> « Je suis le plan du cours : je cadre le système, je montre les besoins, j’analyse le scénario de scan, puis je termine par la conception. La nouveauté du projet est que le score change selon trois maladies et que l’IA est un moteur RAG interne hébergé par l’équipe, avec des sources validées. »
