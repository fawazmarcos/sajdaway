# SajdaWay

SajdaWay est une application mobile gratuite qui aide les utilisateurs à trouver une mosquée ou une salle de prière à proximité, dans leur ville ou lors d'un déplacement.

## Pilotage du développement

Consulter la [feuille de route actuelle](docs/PROJECT_ROADMAP.md) et le [registre des sprints](docs/SPRINT_TRACKING.md) pour connaître les résultats vérifiés, les blocages et la prochaine étape.

## Vision

Construire progressivement un service communautaire fiable, simple et respectueux de la vie privée pour recenser les lieux de prière.

## Socle initial

- Mobile : Flutter et Dart.
- API : Laravel et PHP.
- Données locales et tests : SQLite. PostgreSQL et PostGIS restent à qualifier.
- Authentification mobile : tokens sécurisés et révocables.
- Cartographie : tuiles OpenStreetMap pour les essais. Hébergement à qualifier avant ouverture.

## Structure

- frontend/ : application Flutter Android et iOS.
- backend/ : API Laravel.
- docs/ : cadrage, exigences et feuille de route.

## Principes de qualité

La qualité des données, la confidentialité, la modération, l'accessibilité, les tests et la maintenabilité sont des exigences du produit, pas des améliorations facultatives.

## Première installation locale

Utiliser PHP 8.4 à partir de 8.4.1 avec GD, SQLite, PDO SQLite, DOM, Fileinfo et Mbstring, Composer 2 et Flutter 3.44.4 stable. Le développement iOS nécessite Xcode et un simulateur installé. Les commandes partent de la racine du dépôt, chacune dans un terminal distinct si le processus reste actif.

Sur une **nouvelle copie** sans configuration héritée, préparer Laravel puis lancer le serveur.

```sh
sh scripts/init-local.sh
cd backend
php artisan serve --host=127.0.0.1 --port=8000
```

Le script installe les dépendances verrouillées, crée une clé propre à cette copie et prépare une base SQLite vide. Il refuse de réinitialiser un environnement existant. Pour reprendre une installation, conserver sa clé et sa base, puis relancer uniquement le serveur et le worker. Ne jamais lancer le script de première installation sur le pilote.

```sh
cd backend
php artisan queue:work --tries=3
```

Les nouveaux comptes mobiles doivent confirmer leur adresse avec le code envoyé par e-mail. Configurez le SMTP de l’environnement et laissez le worker actif. Par défaut, les confirmations utilisent la file habituelle. Si vous définissez `EMAIL_VERIFICATION_QUEUE=verification`, démarrez aussi un worker avec `php artisan queue:work database --queue=verification --timeout=50`.


Le modèle local écrit les courriels dans les journaux. Utiliser uniquement des données de test et ne pas partager les journaux. Vérifier le service avec `curl -fsS http://127.0.0.1:8000/api/v1/mosques`. Une liste vide est attendue au premier lancement.

## Application mobile

```sh
cd frontend
flutter pub get --enforce-lockfile
flutter devices
flutter run -d "iPhone 17 Pro Max" --dart-define=SAJDAWAY_API_URL=http://127.0.0.1:8000/api/v1
```

Pour Android en émulation, choisir son identifiant et utiliser http://10.0.2.2:8000/api/v1 en mode debug. Pour le pilote local existant sur iOS, reprendre le port 8765 si le serveur écoute sur ce port. Les sessions sont isolées par URL. Le changement d’adresse peut demander une nouvelle connexion.

## Séparation des environnements

| Contexte | Configuration |
|---|---|
| Développement | Base SQLite locale, débogage, courrier journalisé. HTTP réservé aux adresses locales des émulateurs. |
| Tests | Clé éphémère en CI, SQLite en mémoire, courrier en mémoire et file synchrone. |
| Pilote distant et production | URL HTTPS explicite terminée par /api/v1, clé et base distinctes par environnement, APP_DEBUG=false, transport de courrier et worker dédiés. Aucun secret dans les paramètres de compilation Flutter. |

En profil et en distribution, une configuration manquante, locale ou non sécurisée bloque le démarrage avant la restauration de session. La configuration distante et la remise SMTP restent à vérifier lors de la préparation du pilote. Consulter le [plan de tests](docs/TEST_PLAN.md) pour les contrôles de non-régression.
