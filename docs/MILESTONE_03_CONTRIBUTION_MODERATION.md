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

## M05-E · Distinguer un homonyme d’un doublon

Le nom seul ne détermine plus l’identité d’une mosquée. Le contributeur conserve l’alerte des cinq lieux les plus proches à 100 mètres. Le modérateur examine toutes les fiches publiées dans ce rayon, y compris de l’autre côté d’une limite administrative. Il examine aussi les fiches de la même ville et du même pays qui ont le même nom ou la même adresse, même au-delà du rayon. Les comparaisons ignorent la casse, les accents latins et les variations de ponctuation ou d’espacement. Une adresse manquante ne rapproche pas deux fiches. Les variantes phonétiques et les synonymes restent à apprécier humainement.

### Contrat de modération

Sous Sanctum, un modérateur ou administrateur consulte `GET /api/v1/moderation/contributions/{contribution}/matches`. Les correspondances sont ordonnées par distance en mètres puis par identifiant. Exemple fictif abrégé à une fiche.

```json
{
  "revision": 2,
  "matches": [
    {
      "id": 17, "name": "Mosquée du Marché", "address": "Entrée nord",
      "city": "Cotonou", "country": "Bénin", "latitude": 6.38, "longitude": 2.42,
      "distance_m": 1112, "nearby": false, "same_name": true, "same_address": false
    }
  ]
}
```

Comparer les entrées, les repères et les preuves disponibles. Si deux fiches décrivent le même lieu, refuser avec un motif. Si les informations ne permettent pas de trancher, demander une correction. Si chaque lieu est distinct, transmettre les identifiants réellement examinés dans la décision `PATCH /api/v1/moderation/contributions/{contribution}`.

```json
{"status":"published","revision":2,"distinct_from":[17]}
```

Sans correspondance, le champ peut être omis. Ne jamais remplir automatiquement la confirmation depuis la réponse. Le serveur recalcule la liste dans la transaction. Un écart entraîne un code 409 avec les correspondances à revoir. La proposition et ses photos restent en attente, sans courriel de décision. Une révision obsolète ou une décision déjà prise renvoie aussi 409 et nécessite de recharger le dossier. Une liste mal formée ou répétée renvoie 422. Les codes 401, 403, 404 et 429 indiquent respectivement une session absente, des droits insuffisants, un dossier introuvable ou un dépassement de cadence. La consultation est limitée à 60 requêtes par minute.

La fiche conserve les identifiants confirmés en interne. Le lien unique avec la contribution, l’auteur de la décision et sa date restent disponibles pour l’audit. L’API publique exclut les clés de comparaison et les confirmations. L’interface web de modération relève de M07.

### Exploitation

Appliquer la migration 220000 pendant une pause des écritures. Elle indexe les anciennes fiches et retire l’unicité du triplet nom, ville et pays. Passer par le modèle Mosque pour maintenir les clés. Une modification SQL directe des noms ou adresses contournerait ce calcul. Sur PostgreSQL, les publications sont sérialisées par un verrou de table pendant la vérification et l’écriture. Les lectures publiques restent possibles. Cette stratégie simple vise le volume du pilote. Sur SQLite, la mise à jour conditionnelle de la contribution acquiert le verrou d’écriture.

Avant retour arrière, rechercher les groupes de même nom, ville et pays, archives comprises. La migration refuse de restaurer l’unicité si un tel groupe existe. Conserver une sauvegarde et arbitrer les cas manuellement. Le retour arrière supprime les nouvelles colonnes, y compris les références de comparaison.

## M06-A · Signalement d’une fiche ou d’une photo

La fiche propose six motifs dans un panneau de sélection. Le drapeau sur une image chargée et le bouton de la vue agrandie ciblent cette image. Une illustration de remplacement ne peut pas être signalée comme photo publiée. Fermer le panneau ou changer de motif conserve les précisions. Le formulaire affiche la photo concernée et sa position dans la galerie. Seul son identifiant persistant est transmis.

### Contrat API

Une session Sanctum est nécessaire pour `POST /api/v1/mosques/{mosque}/reports`. Le corps JSON contient un motif obligatoire, des précisions facultatives de 2 000 caractères maximum et, pour une image, un entier positif `photo_id`. Omettre ce champ ou transmettre null pour la fiche.

| Code | Fiche | Photo |
| --- | --- | --- |
| closed | Lieu fermé | Sans objet |
| wrong_location | Position incorrecte | Sans objet |
| duplicate | Doublon | Photo en double |
| incorrect_information | Information incorrecte | Mauvais lieu |
| inappropriate_content | Contenu inapproprié | Contenu inapproprié |
| other | Autre motif | Autre motif |

Exemple de signalement sur une image de la galerie.

```json
{"reason":"incorrect_information","photo_id":58,"details":"La photo montre un autre lieu."}
```

Le serveur renvoie 202 avec `data` contenant id, mosque_id, photo_id, reason, status et created_at. Le statut initial est pending. L’identité vient de la session. La modération reçoit une alerte après validation de la transaction. La file `GET /api/v1/moderation/reports` indique la cible sans exposer le chemin de stockage ni l’identifiant de l’auteur. Le signalement seul ne retire aucun contenu.

- 401 indique une session absente ou expirée. Après reconnexion au même compte, l’utilisateur confirme lui-même le renvoi.
- 404 indique une fiche indisponible ou une photo absente, non publiée ou étrangère à la fiche. Aucun transfert automatique du signalement vers la fiche.
- 409 indique une demande en attente du même compte pour cette cible et ce motif. Un changement de texte ne crée pas un nouveau dossier. Une décision libère la possibilité de signaler à nouveau.
- 422 indique un motif, une photo ou des précisions invalides. Le code 429 limite les tentatives à dix par minute et par compte, y compris les répétitions.

### Migration

SQLite et PostgreSQL utilisent deux index uniques partiels pour les dossiers en attente. Traiter les éventuels doublons historiques avant la migration 230000. Le retour arrière est bloqué si une photo a déjà été ciblée, afin de ne pas convertir silencieusement son signalement en signalement de fiche.

## M06-B · Suivi personnel des signalements

Dans **Mon compte → Mes signalements**, l’auteur retrouve ses envois du plus récent au plus ancien. Il ouvre une ligne pour relire ses précisions et consulter la décision. Le traitement d’un signalement ne retire pas automatiquement la photo ou la fiche.

### Historique privé

`GET /api/v1/reports/mine` exige un jeton Bearer. Même un modérateur y voit uniquement ses propres envois. Le serveur renvoie au plus 20 entrées par ordre décroissant d’identifiant et interdit la mise en cache. Pour continuer, passer la valeur de `next_before_id` dans `?before_id=42` par exemple. La borne est exclusive. Une valeur de retour nulle marque la fin.

```json
{
  "data": [{
    "id": 42, "status": "resolved", "reason": "other",
    "details": "Le nom a changé.", "target": "mosque", "photo_number": null,
    "mosque": {"id": 7, "name": "Mosquée exemple", "city": "Cotonou", "address": null},
    "created_at": "2026-12-09T09:00:00+00:00",
    "reviewed_at": "2026-12-09T10:00:00+00:00", "reply": "Nom corrigé."
  }],
  "next_before_id": null
}
```

Une fiche retirée donne `mosque: null`. Pour une cible `photo`, le numéro commence à 1 et correspond à la galerie publique actuelle. Il reste nul si la photo est indisponible. Aucun chemin de fichier ne figure dans la réponse. Les erreurs prévues sont 401 sans session valide, 422 pour un curseur invalide et 429 au-delà de 60 requêtes par minute.

### Décision et confidentialité

Sur `PATCH /api/v1/moderation/reports/{report}`, un modérateur peut faire passer un dossier `pending` à `resolved` ou `dismissed`. La note obligatoire `moderator_note` reste interne. Seul le message facultatif `reporter_reply` (2 000 caractères maximum) apparaît dans `reply`. Les anciennes notes restent privées. Sans message, le statut suffit. Une seconde décision retourne 409.

Appliquer les migrations avant activation et faire tourner le worker Laravel. Après validation de la transaction, la file envoie à l’auteur encore présent un courriel indiquant la référence, la décision et le chemin vers l’historique. La réponse reste dans l’application. Sauvegarder les réponses avant tout retour arrière de la migration qui supprime leur colonne.

### Contrat de dépôt vérifié en M06-C

Les identifiants dans les URL de dépôt et de décision sont des entiers positifs de 1 à 18 chiffres sans zéro initial. Une forme invalide retourne 404 avant la résolution du modèle.

Pour confirmer un dépôt, le client exige le statut HTTP 202 et un objet `data` contenant un `id` entier positif, le statut `pending`, le motif `reason` et les identifiants `mosque_id` et `photo_id` correspondant à l’envoi. Pour une fiche, `photo_id` doit être présent et nul. Si le reçu est inexploitable, le brouillon reste affiché. Une nouvelle tentative identique pendant la revue retourne 409 sans créer de seconde alerte.

## Consultation des files de modération

Les routes Sanctum `GET /api/v1/moderation/contributions` et `GET /api/v1/moderation/reports` exigent le droit de modération. La réponse conserve la clé `data`. Depuis M07-F, chaque client doit suivre `next_page_url` jusqu’à la valeur `null` pour lire au-delà des 25 premiers dossiers. Le paramètre facultatif `page` accepte un entier de 1 à 1 000 000. Une page invalide renvoie 422, une session absente 401 et un rôle insuffisant 403.

Les propositions en attente sont triées par date décroissante puis par identifiant décroissant. Après une décision, recharger la première page car le contenu se décale. La file et la réponse de décision fournissent le lieu, la révision, le statut et les dates. Elles excluent l’identité du contributeur et les notes de traitement. Les identifiants numériques dans les chemins de l’API v1 doivent être des entiers positifs sur 18 chiffres au plus, sans zéro initial. Un format invalide renvoie 404.

### Relecture par le contributeur

La réponse authentifiée de `GET /api/v1/contributions/mine` inclut `photo_ids` dans l’ordre de dépôt, couverture en premier. L’auteur peut consulter chaque image avec le même jeton via `GET /api/v1/contributions/{id}/photos/{photo}`, y compris pendant la modération. La réponse est un JPEG sans métadonnées. Une photo archivée, absente ou étrangère à la proposition ou au compte renvoie 404. Une requête sans authentification renvoie 401 avec `Accept: application/json`.
