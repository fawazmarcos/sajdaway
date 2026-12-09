# Étape 1 - Socle de qualité

## Objectif

Le socle doit permettre à tout contributeur de récupérer le projet, installer les dépendances, lancer les contrôles et obtenir un résultat reproductible sans connaître l'historique du projet.

## Contrôles ajoutés

- validation Composer stricte ;
- formatage Laravel Pint ;
- analyse statique Flutter ;
- formatage Dart ;
- tests Laravel ;
- tests Flutter ;
- intégration continue GitHub Actions sur les push et pull requests vers main ;
- permissions GitHub Actions limitées à la lecture du dépôt ;
- configuration SMTP locale séparée du dépôt ;
- file de tâches Laravel configurée sur la base de données ;
- migrations locales vérifiées.

## Règle email

L'environnement de test utilise un transport mémoire afin qu'aucun email ne soit envoyé par la CI. L'environnement local peut utiliser le SMTP configuré dans son fichier .env ignoré par Git. Les vraies notifications seront implémentées dans le module de modération, avec des tests utilisant des faux transports.

## Résultat attendu

Avant de commencer le module métier, les contrôles suivants doivent passer localement et dans GitHub Actions :

- composer validate --strict --no-check-publish ;
- vendor/bin/pint --test ;
- php artisan test ;
- dart format --output=none --set-exit-if-changed . ;
- flutter analyze ;
- flutter test .

