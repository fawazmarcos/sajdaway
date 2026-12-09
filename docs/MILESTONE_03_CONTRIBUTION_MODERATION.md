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

## M05-C · Mes contributions

Dans Mon compte, le contributeur choisit l’identité utilisable. Chaque formulaire démarre anonymement, y compris lors d’une correction. Le contributeur doit activer la signature pour ce dépôt. Le serveur contrôle à nouveau le profil. Changer le mode du profil révoque les signatures précédentes.

### API v1 sous Sanctum

- `GET /api/v1/contributions/mine?page=1` renvoie 20 propositions du compte au maximum, de la plus récente à la plus ancienne par identifiant. La réponse contient `data` et `has_more`. Chaque élément comprend les champs du lieu, le statut, la visibilité, la note destinée au contributeur, les dates, `photos_count` et `revision`. Les chemins privés, les identifiants des modérateurs et les motifs internes de retrait restent absents. Une publication retirée apparaît comme archivée.
- `POST /api/v1/contributions/{id}/correct` accepte les champs du dépôt initial, la révision affichée et `photo_action`. Choisir `keep` pour conserver le lot, `remove` pour le supprimer ou `replace` avec un nouveau lot multipart `photos[]`. Les nouveaux fichiers remplacent l’ensemble après validation. Le formulaire propose ces actions sans télécharger les anciennes images.
- Exemple de correction JSON pour conserver les photos et rester anonyme.

```json
{"name":"Entrée sud","city":"Cotonou","country":"Bénin","latitude":6.37,"longitude":2.42,"visibility":"anonymous","revision":1,"photo_action":"keep"}
```

Seul l’auteur peut renvoyer une proposition en état `needs_correction`. La réponse 202 conserve l’identifiant, incrémente la révision et rétablit `pending`. La décision précédente est conservée dans `contribution_corrections`. La transaction remet les photos en attente. Après validation, les modérateurs reçoivent une notification en file. Une proposition refusée reste consultable sans possibilité de renvoi.

Le code 401 indique une session invalide, 404 une proposition absente ou étrangère, 409 une décision ou une version incompatible, 422 des champs invalides et 429 la limite de dix corrections par minute. En cas de réponse incertaine, actualiser le suivi avant de renvoyer.

### Compatibilité de la modération

Pour `PATCH /api/v1/moderation/contributions/{id}`, transmettre la `revision` lue dans la file. Son absence vaut 1 pour les premiers dépôts. Un écran périmé reçoit 409. Les décisions `needs_correction` et `rejected` exigent désormais un `moderator_note` destiné à l’auteur. Le courriel conserve le nom, la décision et son motif au moment du traitement. Ne saisir aucune note interne dans ce champ.

Appliquer la migration de suivi des révisions avant d’activer cette version. Vider la file des anciens courriels par traitement normal avant le changement de format des notifications, puis redémarrer les workers.
