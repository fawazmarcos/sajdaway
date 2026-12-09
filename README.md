# SajdaWay

SajdaWay est une application mobile gratuite qui aide les utilisateurs à trouver une mosquée ou une salle de prière à proximité, dans leur ville ou lors d'un déplacement.

## Pilotage du développement

Consulter la [feuille de route actuelle](docs/PROJECT_ROADMAP.md) et le [registre des sprints](docs/SPRINT_TRACKING.md) pour connaître les résultats vérifiés, les blocages et la prochaine étape.

## Vision

Construire progressivement un service communautaire fiable, simple et respectueux de la vie privée pour recenser les lieux de prière.

## Socle initial

- Mobile : Flutter et Dart.
- API : Laravel et PHP.
- Données : PostgreSQL et PostGIS.
- Authentification mobile : tokens sécurisés et révocables.
- Cartographie : fournisseur à sélectionner après comparaison des coûts et de la couverture.

## Structure

- frontend/ : application Flutter Android et iOS.
- backend/ : API Laravel.
- docs/ : cadrage, exigences et feuille de route.

## Principes de qualité

La qualité des données, la confidentialité, la modération, l'accessibilité, les tests et la maintenabilité sont des exigences du produit, pas des améliorations facultatives.

## Démarrage local

```bash
cd backend
php artisan serve

cd frontend
flutter run
```

Les intégrations cartographiques, le stockage des photos et les variables d'environnement seront configurés dans une étape dédiée.

