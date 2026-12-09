# Jalon 4 - Pilote et médias

## Avancement réalisé

Le parcours de contribution accepte maintenant une photo facultative depuis la galerie mobile. Le fichier est envoyé en multipart, validé par Laravel sur son type, son format, sa taille et son nombre maximal.

Les photos sont stockées dans un espace séparé avec un statut pending. Elles ne sont pas exposées au public pendant la modération. Lorsqu'une contribution est publiée, les fichiers sont déplacés vers l'espace prévu pour les mosquées publiées et leur statut devient published.

La géolocalisation réelle et le marqueur ajustable sont également disponibles dans le formulaire de contribution.

## Vérifications

- 9 tests Laravel réussis ;
- test d'upload image avec stockage simulé ;
- analyse Flutter sans erreur ;
- tests Flutter réussis ;
- formatage Laravel et Dart réussi ;
- permissions Android et iOS configurées.

## Interface mobile de modération

Une interface mobile séparée permet à un modérateur de se connecter, consulter les contributions en attente et choisir entre publication, demande de correction et rejet. L'accès est refusé par l'API aux comptes qui ne disposent pas du rôle requis.

La validation des données réelles de Cotonou devra être effectuée avec des sources ou des responsables locaux ; les données de démonstration ne sont pas présentées comme officielles.

