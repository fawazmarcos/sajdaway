# Sprint 00 - Cadrage du pilote de Cotonou

## Statut

Étape validée par le porteur du projet et préparée pour exécution.

## Décisions confirmées

Le premier territoire de lancement est le Bénin, avec Cotonou comme ville pilote. Le périmètre international reste l'ambition du produit, mais le développement et les premiers tests seront concentrés sur cette zone afin de maîtriser la qualité des données et la capacité de modération.

Les nouvelles mosquées ne seront pas publiées directement. Toute contribution devra être enregistrée avec un statut d'attente et soumise à une modération avant de devenir visible par le public.

Le système d'email est une exigence dès le début. Il servira notamment à notifier les modérateurs d'une nouvelle contribution ou d'un signalement, puis à informer le contributeur lorsque sa contribution est publiée, rejetée ou nécessite une correction.

La configuration SMTP locale de SajdaWay a été initialisée à partir du projet Agrowa indiqué par le porteur du projet. Les secrets ont été utilisés uniquement dans le fichier local ignoré par Git et ne sont pas copiés dans le dépôt ni dans la documentation.

## Règles de publication

Une contribution suit au minimum les états suivants :

- en attente de modération ;
- publiée ;
- à corriger ;
- rejetée ;
- archivée.

Une fiche en attente, rejetée ou archivée ne doit pas apparaître dans les résultats publics. Une action de modération doit conserver son auteur, sa date, sa décision et, lorsque cela est nécessaire, une justification compréhensible.

## Notifications prévues

Les notifications email seront conçues dès le socle fonctionnel afin d'éviter une intégration tardive.

Les premiers événements à couvrir sont :

- nouvelle mosquée à modérer ;
- nouveau signalement à examiner ;
- contribution publiée ;
- contribution rejetée ;
- correction demandée au contributeur ;
- échec technique d'un envoi à surveiller côté administration.

Les emails ne devront pas contenir de secret, de token ou de données de localisation personnelle inutiles. Les envois seront préparés pour être traités par une file de tâches afin de ne pas ralentir l'action de l'utilisateur.

## Questions reportées mais identifiées

- choix définitif du fournisseur cartographique ;
- liste initiale des modérateurs ;
- adresse officielle d'envoi SajdaWay ;
- délai de conservation des contributions rejetées ;
- méthode de vérification des responsables de mosquées.

## Critères de sortie du sprint

Le cadrage de Cotonou sera considéré comme terminé lorsque :

- la zone pilote sera représentée dans la configuration et la documentation ;
- le statut de modération préalable sera repris dans les exigences ;
- les événements email seront listés et priorisés ;
- la configuration SMTP locale sera vérifiée sans exposer ses secrets ;
- les variables nécessaires seront documentées dans le fichier d'exemple ;
- les prochaines tâches techniques seront ordonnées dans le backlog.

## Étape suivante proposée

**Étape 1 - Audit et consolidation du socle de qualité.**

Elle consistera à vérifier l'installation complète, les environnements, la configuration des files, les tests, l'intégration continue, la gestion des erreurs et la capacité à envoyer un email de test sans exposer de secret.
