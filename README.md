<div align="center">

# ScanWise

**Scannez un produit, sachez s'il convient à votre santé.**

Application mobile d'assistance nutritionnelle pour les personnes atteintes de<br>
diabète de type 2, d'hypertension artérielle ou d'hypercholestérolémie.

[![Flutter CI](https://github.com/rimjabal/ScanWise/actions/workflows/flutter-ci.yml/badge.svg?branch=main)](https://github.com/rimjabal/ScanWise/actions/workflows/flutter-ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?logo=fastapi&logoColor=white)
![Ollama](https://img.shields.io/badge/Ollama-Qwen2.5_7B-000000?logo=ollama&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-3FCF8E?logo=supabase&logoColor=white)

<img src="docs/images/accueil.png" width="23%" alt="Écran d'accueil">
<img src="docs/images/produit.png" width="23%" alt="Fiche produit avec les scores et l'alerte">
<img src="docs/images/analyse.png" width="23%" alt="Analyse de l'IA avec ses sources">
<img src="docs/images/chat.png" width="23%" alt="Chat nutritionnel">

</div>

## Le projet

Les applications de notation donnent la même note à tout le monde. ScanWise calcule un **score personnel**, adapté à la maladie, aux allergies et au régime de l'utilisateur, et l'explique avec des **sources médicales citées** (OMS, NIH, USDA).

- **Le score est décidé par des règles**, codées et testées, sur le téléphone. L'IA l'explique, elle ne le décide jamais.
- **L'IA est hébergée par l'équipe** : un modèle Ollama sur une base de données RAG de 12 documents officiels. Aucune donnée de santé n'est envoyée à une IA tierce.
- **L'application reste utile sans le serveur** : le scan, les scores et les alertes continuent de fonctionner.

> ScanWise ne donne pas d'avis médical. Les questions de diagnostic ou de médicament sont refusées et renvoyées vers un médecin.

## Fonctionnalités

| | |
|---|---|
| **Scan** | Code-barres, saisie manuelle ou photo de la liste d'ingrédients |
| **Scores** | Score général et score personnel de 0 à 100, avec le détail du calcul |
| **Alertes** | 14 allergènes réglementaires, allergies libres et conflits avec le profil |
| **Assistant IA** | Explication du produit, chat nutritionnel, alternatives et plan de repas |
| **Suivi** | Journal alimentaire, besoins caloriques et courbe de poids |
| **Pratique** | Français, anglais et arabe, historique hors connexion, carte des magasins |

<div align="center">
<img src="docs/images/plan.png" width="23%" alt="Plan de repas">
<img src="docs/images/recherche.png" width="23%" alt="Recherche d'un aliment">
<img src="docs/images/suivi.png" width="23%" alt="Suivi de l'alimentation">
<img src="docs/images/historique.png" width="23%" alt="Historique des scans">
</div>

## Architecture

```mermaid
flowchart LR
    subgraph Telephone["Téléphone"]
        APP["Application Flutter<br>scores et alertes"]
        DB[("SQLite<br>hors connexion")]
    end
    subgraph Serveur["Serveur de l'équipe"]
        API["API FastAPI<br>garde-fous"]
        RAG[("ChromaDB<br>documents officiels")]
        LLM["Ollama<br>Qwen2.5 7B"]
    end
    APP --- DB
    APP -->|HTTP| API
    API --> RAG
    API --> LLM
    APP -->|HTTPS| SUP["Supabase<br>comptes et données"]
    APP -->|HTTPS| OFF["Open Food Facts<br>produits"]
    APP -->|HTTPS| OSM["OpenStreetMap<br>magasins"]
```

## Démarrage rapide

**Prérequis :** Flutter avec Dart 3.13 ou plus récent, Python 3.12 ou plus récent, [Ollama](https://ollama.com/download) et un téléphone Android.

**1. Le serveur IA** (PowerShell)

```powershell
cd server
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
ollama pull qwen2.5:7b-instruct
ollama pull bge-m3
python ingest.py
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

**2. L'application**, dans un second terminal

```powershell
copy .env.example .env   # puis renseigner Supabase et l'adresse du serveur
flutter pub get
flutter run
```

La configuration de Supabase, les réglages et le dépannage sont décrits dans le [guide technique](docs/guide-technique.md).

## Tests

| Partie | Commande | Tests |
|---|---|---|
| Application | `flutter test` | 100 |
| Serveur IA | `python -m pytest`, dans `server/`, après `pip install -r requirements-dev.txt` | 201 |

Les tests de l'application sont lancés par GitHub Actions à chaque pull request vers `main` ou `develop`.

## Organisation du dépôt

| Dossier | Contenu |
|---|---|
| [`lib/`](lib) | Application Flutter : écrans, services, modèles |
| [`server/`](server) | Serveur IA : API, RAG, garde-fous, base de connaissances |
| [`supabase/`](supabase) | Schéma de la base de données et règles de sécurité |
| [`test/`](test) | Tests de l'application |
| [`docs/`](docs) | Documentation |

**Documentation :** [guide technique](docs/guide-technique.md) · [serveur IA](server/README.md) · [workflow Git et DevOps](docs/devops.md) · [cahier des charges](docs/Cahier_De_Charge_ScanWise.pdf)

## Équipe

| | |
|---|---|
| **Rim Jabal** | [@rimjabal](https://github.com/rimjabal) |
| **Yassine Jaabouk** | [@Yassine-Jabbouk](https://github.com/Yassine-Jabbouk) |

Projet de fin d'année, École Marocaine des Sciences de l'Ingénieur (EMSI), 2026-2027.<br>
Encadrant : Pr. Omar EL BEGGAR.
