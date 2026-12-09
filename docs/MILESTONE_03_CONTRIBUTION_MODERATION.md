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


## M05-A · Confirmer l’entrée avant le dépôt

L’utilisateur touche la carte au niveau de la porte accessible ou demande sa position sur place. Le centre initial de la carte ne vaut jamais sélection. Après une mesure GPS, le formulaire affiche la précision fournie par le téléphone. Dès que le contributeur ajuste le repère à la main, cette précision disparaît. Une ancienne mesure qui arrive plus tard ne remplace pas le point choisi.

Un refus ou un service désactivé laisse la carte utilisable. Le retour des réglages relance la localisation une fois si l’utilisateur a demandé cette action. Un nouvel appui manuel annule cette reprise. Le délai global de localisation est de 30 secondes.

### Contrôle de proximité

« Confirmer l’entrée » interroge la route publique existante `POST /api/v1/mosques/nearby`. Le corps JSON contient uniquement le point choisi, le rayon en kilomètres et la taille de la page.

```json
{"latitude":6.3608,"longitude":2.4541,"radius_km":0.1,"per_page":5}
```

Le mobile affiche jusqu’à cinq fiches publiées dans un rayon de 100 mètres, les plus proches en premier. Le contrôle s’effectue sans filtre de nom ni de ville pour éviter de manquer une fiche mal orthographiée ou rattachée à un quartier voisin. Le contributeur peut consulter une fiche, revenir au brouillon ou confirmer que le lieu est distinct. La proximité seule ne justifie ni fusion ni rejet. L’absence de résultat ne garantit pas l’absence de doublon, notamment parmi les propositions privées ou simultanées.

Le contrôle porte sur le repère courant. En cas de panne, le brouillon est conservé et la confirmation doit être relancée. Changer de repère oblige à vérifier le nouveau point. La confirmation ne crée aucune contribution. Seul le bouton de soumission déclenche le dépôt authentifié en modération. La vérification de proximité accompagne le parcours mobile et ne constitue pas une contrainte d’unicité serveur.

### Limite du pilote

La ville de dépôt reste Cotonou. En l’absence de périmètre administratif validé, un avertissement apparaît au-delà de 20 km du centre initial de la carte (6,3703° N, 2,3912° E), avant l’envoi du point à la recherche de proximité. Ce seuil provisoire sert à repérer une erreur grossière, par exemple une localisation de simulateur à l’étranger. Le contributeur peut corriger le repère ou poursuivre explicitement. La modération doit vérifier la commune et l’entrée réelle.
