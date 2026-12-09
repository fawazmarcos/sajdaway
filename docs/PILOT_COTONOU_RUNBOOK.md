# Pilote Cotonou - Runbook de validation

## Objectif

Valider SajdaWay dans une zone limitée avant toute extension à d'autres villes. Le pilote doit mesurer l'utilité réelle de la recherche, la précision des positions, la qualité des contributions et la capacité de modération.

## Règle sur les données

Les données actuellement présentes dans le seeder sont des données de démonstration. Elles ne doivent pas être présentées comme des mosquées vérifiées.

Une fiche réelle pourra être publiée uniquement après vérification par une source identifiable : visite terrain, responsable de la mosquée, source cartographique dont la licence autorise l'utilisation ou confirmation communautaire documentée.

Aucune donnée ne sera importée automatiquement en production sans vérification de la licence, de la position et de l'état du lieu.

## Préparation des données

Pour chaque mosquée candidate, le pilote doit collecter :

- nom public ;
- position confirmée ;
- quartier ou adresse ;
- source de l'information ;
- date de vérification ;
- nom de la personne ou de l'organisation ayant confirmé ;
- photo autorisée, si disponible ;
- statut de vérification ;
- commentaire éventuel sur l'accès ou les horaires.

Les coordonnées personnelles de la personne qui vérifie ne doivent pas être enregistrées dans la fiche publique.

## Scénarios terrain

### Recherche

1. Ouvrir l'application à Cotonou.
2. Refuser puis autoriser la localisation.
3. Rechercher une mosquée par quartier.
4. Vérifier l'affichage sur carte et dans la liste.
5. Ouvrir une fiche.
6. Vérifier la position et l'accès à l'itinéraire.

### Contribution

1. Créer un compte de test.
2. Ouvrir le parcours d'ajout.
3. Utiliser la position actuelle.
4. Déplacer le marqueur.
5. Ajouter une photo autorisée.
6. Soumettre la contribution.
7. Vérifier qu'elle n'apparaît pas dans la recherche publique avant modération.

### Modération

1. Se connecter avec un compte modérateur de test.
2. Consulter la file d'attente.
3. Vérifier le nom, la position, l'adresse et la photo.
4. Publier, demander une correction ou rejeter.
5. Vérifier la notification email attendue.
6. Vérifier que seule une contribution publiée apparaît publiquement.

### Signalement

1. Ouvrir une fiche publiée.
2. Signaler une position incorrecte ou une information obsolète.
3. Vérifier la présence du signalement dans la file de modération.
4. Traiter le signalement.
5. Vérifier la traçabilité de la décision.

## Critères de réussite

Le pilote est acceptable lorsque :

- les utilisateurs trouvent une mosquée sans assistance ;
- les permissions de localisation sont compréhensibles ;
- les positions sont suffisamment précises pour rejoindre le lieu ;
- une contribution en attente est invisible publiquement ;
- un modérateur peut prendre une décision complète ;
- les emails de workflow sont reçus ou leur échec est visible ;
- les photos non conformes sont rejetées ;
- aucun secret ou historique de déplacement n'est exposé ;
- les erreurs réseau et les réessais sont compréhensibles.

## Journal de terrain

Pour chaque test, consigner :

- date et appareil ;
- version de l'application ;
- zone testée ;
- scénario ;
- résultat attendu ;
- résultat observé ;
- anomalie ;
- gravité ;
- correction ou décision.

## Décision d'expansion

L'extension à une autre ville ne doit être décidée qu'après analyse des données, des signalements, des coûts, des délais de modération et des retours utilisateurs.

