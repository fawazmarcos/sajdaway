# Jalon 3 - Contribution contrôlée et modération

## Résultat

SajdaWay possède maintenant un premier workflow complet de contribution contrôlée.

## Authentification

L'API permet de créer un compte, de se connecter et de révoquer le token courant. Les tokens mobiles sont gérés par Laravel Sanctum.

La consultation publique des mosquées reste accessible sans compte. Un compte est nécessaire pour proposer une mosquée ou signaler une fiche.

## Contribution

Un utilisateur connecté peut soumettre :

- le nom ;
- une adresse ou un quartier ;
- la ville et le pays ;
- les coordonnées confirmées ;
- le niveau de visibilité de son identité.

Toute nouvelle contribution est créée avec le statut pending. Elle n'est pas visible dans la recherche publique.

## Modération

Les rôles moderator et admin peuvent consulter les contributions en attente et les traiter.

Les décisions disponibles sont :

- published ;
- needs_correction ;
- rejected ;
- archived.

Lorsqu'une contribution est publiée, une fiche publique de mosquée est créée. Les fiches non publiées ne sont pas exposées par l'API publique.

## Signalements

Un utilisateur connecté peut signaler une mosquée pour :

- fermeture ;
- doublon ;
- mauvaise position ;
- informations incorrectes ;
- contenu inapproprié ;
- autre motif.

Les signalements sont créés avec le statut pending et sont transmis à la modération.

## Notifications

Les notifications email sont prévues pour :

- avertir les modérateurs d'une nouvelle contribution ou d'un signalement ;
- informer le contributeur d'une publication ;
- demander une correction ;
- informer d'un rejet ou d'un archivage.

Les notifications implémentent le traitement en file. Les tests utilisent des notifications simulées et n'envoient aucun email réel.

## Mobile

L'application permet maintenant :

- d'ouvrir le parcours d'ajout depuis la recherche ;
- de créer un compte ou de se connecter ;
- de soumettre une contribution ;
- d'afficher la confirmation d'envoi pour modération.

La capture GPS réelle et le déplacement interactif du marqueur feront partie de la finition du parcours avant le pilote.

## Vérifications

- 8 tests Laravel réussis ;
- Pint réussi ;
- Composer valide ;
- analyse Flutter réussie ;
- tests Flutter réussis ;
- workflow de migrations vérifié ;
- aucun secret ajouté au dépôt.

