# ScanWise — workflow Git & DevOps

Ce document décrit le fonctionnement du dépôt et la démarche de collaboration
utilisée pour le projet ScanWise.

## 1. Modèle de branches

| Branche | Rôle |
|---|---|
| `main` | Version stable, prête à être présentée ou livrée. |
| `develop` | Branche d’intégration : les fonctionnalités y sont fusionnées après vérification. |
| `feature/...` | Une branche par fonctionnalité ou par lot cohérent de changements. |

Chaque fonctionnalité part de `develop`, puis y revient par une fusion
`--no-ff`. Cela conserve une trace lisible du travail et permet d’identifier
facilement les changements apportés par chaque lot.

## 2. Convention de commits

Les messages suivent une convention proche de *Conventional Commits* :

```text
type(scope): résumé court

Corps optionnel : contexte, décision, limite connue.
```

Types utilisés :

- `feat` : nouvelle fonctionnalité ;
- `fix` : correction de bug ;
- `test` : ajout ou adaptation de tests ;
- `docs` : documentation ;
- `ci` : intégration continue ;
- `chore` : maintenance, configuration, dépendances ;
- `merge` : fusion d’une branche.

Exemples :

```text
feat(auth): ajouter la connexion et le profil utilisateur
feat(scan): calculer le score produit et le score personnalisé
test: couvrir les règles alimentaires et le mapping Supabase
docs: ajouter le dossier de conception COO
```

## 3. Workflow quotidien

```bash
git checkout develop
git pull origin develop
git checkout -b feature/ma-fonctionnalite

# développement + tests
flutter analyze
flutter test

git add <fichiers>
git commit -m "feat(scope): description"
git push -u origin feature/ma-fonctionnalite
```

Ensuite :

1. ouvrir une pull request vers `develop` ;
2. relire le diff et vérifier la CI ;
3. fusionner avec `--no-ff` ;
4. supprimer la branche de fonctionnalité.

## 4. Intégration continue

Le workflow GitHub Actions se trouve dans
[`.github/workflows/flutter-ci.yml`](../.github/workflows/flutter-ci.yml).

Il s’exécute sur les pushes et les pull requests vers `main` et `develop`, et
effectue :

1. `flutter pub get`
2. `flutter analyze`
3. `flutter test`

Le projet doit rester vert avant toute fusion.

## 5. Avancement de la chaîne DevOps

| Étape | Outils | État |
|---|---|---|
| Versions et branches | Git, GitHub, pull requests | Fait |
| CI de l’application | GitHub Actions, flutter_test | Fait |
| CI du serveur IA | GitHub Actions, pytest | À faire |
| Conteneurs | Docker, Docker Compose | À faire |
| Tests de l’API | Postman, Newman | À faire |
| Infrastructure | Terraform | À faire |
| Livraison | GitHub Releases, GitHub Container Registry | À faire |
| Sécurité | Trivy, Gitleaks, Dependabot | À faire |
| Supervision | Prometheus, Grafana | À faire |

## 6. Commandes utiles

```bash
git log --oneline --graph --decorate --all
git branch -a
git status
git diff
git remote -v
```

## 7. Remarque sur l’historique

L’historique du dépôt est réel : les commits sont créés au moment du travail,
avec l’identité de leur auteur. Aucune date de commit n’est antidatée.
