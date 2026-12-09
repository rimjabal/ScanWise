# 1. Définition des besoins

> Nouveau cadrage appliqué ici : **3 maladies chroniques uniquement** (diabète de type 2, hypertension artérielle, hypercholestérolémie) et **moteur RAG interne** à la place d'une API de modèle généraliste.  
> Le code Flutter réel n'est pas modifié : ces fiches décrivent la cible des diagrammes.

---

## 1.1 Tableau des exigences

| Ref. | Exigence fonctionnelle | Acteur principal | Autres acteurs |
|---|---|---|---|
| R1 | Créer un compte (register) | Utilisateur | Supabase Auth |
| R2 | Se connecter (login) | Utilisateur | Supabase Auth |
| R3 | Réinitialiser le mot de passe | Utilisateur | Supabase Auth |
| R4 | Choisir **une maladie parmi 3** : diabète / hypertension / cholestérol | Utilisateur | Supabase Postgres |
| R5 | Choisir la langue (FR/EN/AR, RTL en arabe), le thème et « Reduce motion » | Utilisateur | — |
| R6 | Scanner un code-barres avec la caméra | Utilisateur | Appareil (caméra) |
| R7 | Saisir un code-barres manuellement | Utilisateur | — |
| R8 | Photographier une liste d'ingrédients | Utilisateur | Appareil, RAG interne |
| R9 | Récupérer un produit alimentaire, produits locaux d'abord | Utilisateur | Open Food Facts |
| R10 | Calculer le score général 0–100 sur l'appareil | Utilisateur | — |
| R11 | Calculer le **score adapté à la maladie** | Utilisateur | Base de connaissances |
| R12 | Appliquer les critères : sucres/glucides/IG/fibres, sel/sodium/potassium, gras saturés/trans/fibres | Utilisateur | — |
| R13 | Afficher les **sources médicales** : OMS, ADA, DASH, ESC/EAS | Utilisateur | Moteur RAG interne |
| R14 | Afficher additifs et ingrédients à risque | Utilisateur | — |
| R15 | Proposer des alternatives plus adaptées, marocaines d'abord | Utilisateur | OFF, RAG interne |
| R16 | Discuter avec le moteur RAG et afficher les références | Utilisateur | RAG, Supabase |
| R17 | Rechercher un aliment local (texte ou voix), quantité et macros | Utilisateur | Micro, OFF, RAG |
| R18 | Ajouter un aliment à la journée | Utilisateur | Supabase `food_logs` |
| R19 | Renseigner le profil Gym (âge, sexe, taille, poids, objectif, activité) | Utilisateur | — |
| R20 | Calculer BMR, TDEE, macros, IMC et durée estimée compatibles maladie | Utilisateur | — |
| R21 | Suivre le poids et afficher un graphique | Utilisateur | Supabase `weight_logs` |
| R22 | Générer un plan de repas conforme à la maladie | Utilisateur | RAG interne |
| R23 | Consulter historique et favoris, même hors ligne | Utilisateur | SQLite local |
| R24 | Synchroniser scans, favoris, profil et messages | Utilisateur | Supabase, SQLite |
| R25 | Trouver les supermarchés proches sur une carte | Utilisateur | GPS, Overpass / OSM |
| R26 | Activer / désactiver les effets 3D et « Reduce motion » | Utilisateur | Gyroscope |
| R27 | Afficher l'interface en arabe avec mise en page RTL | Utilisateur | — |
| R28 | Rouvrir un produit déjà scanné sans réseau | Utilisateur | SQLite local |
| R29 | Supprimer un scan ou un favori | Utilisateur | Supabase, SQLite |
| R30 | Afficher explications et sources dans les 3 langues | Utilisateur | RAG, ARB |

---

## 1.2 Acteurs

![Diagramme des acteurs](01_Definition_Besoins/ACT_00_Acteurs.png)

| Acteur | Type | Rôle |
|---|---|---|
| **Utilisateur** | Principal | Scanne, consulte son score et son score maladie, gère son profil et sa nutrition. |
| Utilisateur non connecté | Principal (généralisation) | Accède à Login/Register puis hérite des besoins de l'utilisateur connecté. |
| **Moteur RAG interne** | Secondaire | Modèle open source hébergé par l'équipe ; rédige uniquement à partir de la base validée. |
| **Base de connaissances validée** | Secondaire | OMS, ADA, DASH, ESC/EAS ; fournit les extraits et les références. |
| Supabase Auth / Postgres / Storage | Secondaire | Comptes, profil maladie, scans, favoris, chat, plans, poids, avatar. |
| Open Food Facts | Secondaire | Données produits et produits locaux marocains. |
| OpenStreetMap / Overpass / Nominatim | Secondaire | Magasins proches et tuiles de carte, sans clé API. |
| Appareil | Secondaire | Caméra, GPS, gyroscope, micro, vibration. |

---

## 1.3 Contexte statique

![Contexte statique](01_Definition_Besoins/CTX_01_ContexteStatique.png)

L'utilisateur porte les besoins fonctionnels ; le moteur RAG et sa base validée fournissent les explications, Supabase la persistance, OFF les produits et OSM la carte.

---

## 1.4 Cas d'utilisation

### Vue globale

![Cas globaux](01_Definition_Besoins/UC_00_VueGlobale.png)

### Compte & profil maladie

![Auth et profil](01_Definition_Besoins/UC_01_AuthProfil.png)

### Scan & score maladie

![Scan et score](01_Definition_Besoins/UC_02_ScanScore.png)

### Food & Gym

![Food et Gym](01_Definition_Besoins/UC_03_FoodGym.png)

### RAG & services transverses

![RAG et services](01_Definition_Besoins/UC_04_AI_Services.png)

**Relations clés**

- `<<include>>` : *Scanner* → *Récupérer le produit* → *Score général* → *Score maladie* → *Critères nutritionnels*.
- `<<extend>>` : *Photo des ingrédients* étend le scan ; *Sources médicales* et *Alternatives locales* étendent le score ; *Chat RAG* étend le score maladie.
- `<<generalise>>` : *Saisie manuelle* spécialise *Scanner*.

---

## 1.5 Description sommaire

| Use case | Déclencheur | Enchaînement sommaire | Terminaison |
|---|---|---|---|
| S'inscrire | Tap « Register » | Email/mot de passe → compte → choix maladie | Home |
| Se connecter | Tap « Login » | Validation → Supabase → profil maladie → sync | Home |
| Scanner | Ouverture `/scanner` | Caméra → code → produit → 2 scores → sauvegarde | Fiche produit |
| Photo ingrédients | Produit introuvable | Photo → OCR → estimation + explication RAG | Score « Estimated » sourcé |
| Score maladie | Produit chargé | Nutrition + additifs + bio → règles maladie → sources | `ScoreResult` |
| Sources médicales | Tap « Voir les sources » | RAG interroge la base validée | Extrait + référence |
| Alternatives locales | Score faible | Même catégorie, Maroc d'abord | Carousel d'alternatives |
| Chat RAG | Tap « Ask » | Question + produit + maladie → réponse citée | Bulle + sources |
| Recherche aliment | Saisie « 2 eggs » | Local → OFF → estimation RAG → macros | Résultats |
| Plan de repas | Tap « Meal plan » | RAG → contrôle maladie (≤ 3 essais) → save | Plan sûr |
| Synchronisation | Login / scan | Push local → suppressions → favoris → pull | Données à jour |
| Carte magasins | Tap carte | GPS → Overpass → repli → tri | Carte + liste |

---

## 1.6 Traçabilité

| Exigences | Cas d'utilisation |
|---|---|
| R1–R5, R27 | S'inscrire, Se connecter, Profil maladie, Configurer |
| R6–R16, R28–R30 | Scanner, Photo OCR, Score maladie, Sources, Alternatives, Chat, Historique |
| R17–R18 | Rechercher un aliment, Ajouter à la journée |
| R19–R22 | Profil Gym, Objectifs, Suivi poids, Plan de repas |
| R23–R26 | Sync hors ligne, Carte, Reduce motion, Copie locale |
