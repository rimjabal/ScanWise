# 4. Diagrammes supplémentaires

Cinq diagrammes ajoutés au plan du cours pour rendre le dossier directement exploitable.

---

## 4.1 Navigation Flutter

![Navigation](09_Diagrammes_Supplementaires/FLOW_01_Navigation.png)

`Splash → Login → Register → Profile Setup (maladie) → Home`, puis scanner, recherche, Gym, historique, favoris, carte et réglages. Le chat RAG s'ouvre depuis la fiche produit.

---

## 4.2 Modèle physique Supabase (cible)

![ERD Supabase](09_Diagrammes_Supplementaires/ERD_01_Supabase.png)

- `profiles` ne porte plus que les 3 indicateurs : `diabetic`, `hypertension`, `high_cholesterol`.
- `health_conditions(code, source)` conserve le choix et sa référence (3 lignes max par utilisateur).
- `scans.disease_score` et `chat_messages.sources` ajoutent la traçabilité.
- RLS : un utilisateur ne voit que ses lignes.

> Ce schéma est la cible des diagrammes ; `supabase/schema.sql` réel n'est pas modifié.

---

## 4.3 Modèle physique SQLite (hors ligne)

![ERD SQLite](09_Diagrammes_Supplementaires/ERD_02_SQLite.png)

`disease_score`, `synced`, `deleted` et `product_json` permettent de rouvrir un produit sans réseau et de synchroniser plus tard.

---

## 4.4 Temps — génération RAG sourcée

![Temps RAG](09_Diagrammes_Supplementaires/TIME_01_RAG_Sources.png)

1. Question ou produit reçu.
2. Recherche dans la base validée : OMS, ADA, DASH, ESC/EAS.
3. Extraits pertinents sélectionnés.
4. Le modèle open source hébergé rédige **uniquement** à partir de ces extraits.
5. Réponse renvoyée avec citations. Si la base est indisponible : « sources indisponibles », aucun score modifié.

---

## 4.5 Formule du score

![Formule](09_Diagrammes_Supplementaires/FLOW_02_FormuleScore.png)

- **Aliment** : `score = 0.6 × nutrition + 0.3 × additifs + 0.1 × bio`, plafond 49 si additif à risque élevé.
- **Diabète** : sucres, glucides, index glycémique, fibres — OMS/ADA.
- **Hypertension** : sel, sodium, potassium — OMS/DASH.
- **Cholestérol** : graisses saturées, trans, fibres — ESC/EAS.

---

## 4.6 Synthèse

```text
Caméra / recherche locale
        ↓
Produit ou FoodItem
        ↓
ScoreService (sur l'appareil)
        ↓
PersonalScoreService (3 maladies) ←→ KnowledgeBase (OMS/ADA/DASH/ESC)
        ↓
SQLite scanwise.db (synced = 0)
        ↓
CloudSyncService → Supabase (RLS)

RagService (serveur interne) → réponses citées uniquement
```

Cette chaîne garantit : scoring hors ligne, maladie au centre, explications sourcées, données personnelles maîtrisées.
