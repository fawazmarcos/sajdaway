# Consultation d’une mosquée et de ses photos

## Ouverture depuis la carte ou la liste

L’application demande la fiche à chaque ouverture. Pendant la vérification, elle masque les données du résultat de recherche et les actions associées. Une erreur de réseau permet de réessayer. Si le lieu a été retiré, il disparaît aussi des résultats au retour. L’application conserve la distance à vol d’oiseau uniquement si les coordonnées sont identiques.

La fiche indique la dernière date de vérification connue. La signature dépend de l’accord donné lors de la contribution et des préférences actuelles du compte. Une signature absente reste masquée. Une illustration explicitement identifiée remplace la galerie en l’absence de photo publiée.

## Publication des médias

Le formulaire mobile prépare jusqu’à cinq images de 2 048 pixels par côté. L’API accepte les fichiers JPEG, PNG et WebP de 5 Mo au maximum et limite chaque dimension à 4 096 pixels pour borner la mémoire nécessaire au décodage. Un dépassement renvoie le code 422. Le serveur conserve les originaux en stockage privé.

La décision de publication porte aujourd’hui sur la contribution entière, photos comprises. Le contrôle visuel par le modérateur reste indispensable, notamment pour les visages et les informations personnelles. L’espace web de modération avec examen des pièces privées relève de M07. La modération ne fait pas partie de l’application mobile.

## Contrat public de l’API v1

Les deux routes sont accessibles sans jeton et partagent la limite de 60 requêtes par minute des recherches. Le code 429 indique un dépassement. Les réponses de détail et d’image portent la directive HTTP `private, no-store`.

### GET /api/v1/mosques/{mosque}

Le code 200 renvoie une fiche dans `data`. Exemple fictif abrégé aux champs utiles au rendu.

```json
{
  "data": {
    "id": 7,
    "name": "Mosquée test",
    "city": "Cotonou",
    "country": "Bénin",
    "coordinates": {"latitude": 6.37, "longitude": 2.42},
    "last_verified_at": "2026-12-09T08:40:32+00:00",
    "signature": "Soleil",
    "photo_ids": [12, 13]
  }
}
```

Les champs `signature` et `last_verified_at` peuvent être nuls. La collection `photo_ids` est ordonnée et peut être vide. Les réponses de recherche ne la chargent pas. Une fiche absente ou retirée renvoie 404.

### GET /api/v1/mosques/{mosque}/photos/{photo}

Le mobile construit le chemin à partir des deux identifiants sur le serveur configuré. À chaque lecture, Laravel vérifie la publication de la fiche, de la contribution et de la photo ainsi que leur rattachement. Une référence étrangère, un retrait ou un original manquant renvoie 404. Une erreur d’encodage peut renvoyer 503. Le mobile permet de recharger le seul cliché en échec.

Le code 200 fournit une image JPEG de 1 600 pixels au maximum sur son grand côté. GD réencode les pixels sans les métadonnées de l’original. Les copies restent dans le répertoire privé `previews/v1`, indexées par empreinte du contenu. Elles peuvent être supprimées et seront régénérées à la demande. Le retrait interdit les lectures suivantes, sans effacer les fichiers privés ni rappeler une image déjà affichée.

## Validation du pilote

Les données de démonstration ne permettent pas de confirmer l’emplacement réel des entrées à Cotonou. Les essais d’itinéraire relèvent de M04-B.

## Itinéraire depuis la fiche

Le panneau présente la destination de la fiche chargée, son adresse et ses coordonnées dans l’ordre latitude, longitude. Il signale explicitement les fiches de démonstration. Sur iOS, on peut choisir Plans ou Google Maps. Android propose Google Maps. Le système ouvre le lien HTTPS dans une application compatible ou un navigateur. Une ouverture acceptée ne garantit ni le calcul du parcours ni l’exactitude de l’entrée.

SajdaWay transmet uniquement la destination au service choisi. Aucun point de départ, jeton, nom de contributeur ou identifiant de fiche ne figure dans le lien. L’application de navigation gère elle-même le départ et les éventuelles demandes de localisation. La copie des coordonnées exige une action explicite.

Un seul lancement est possible à la fois. Si le système refuse ou ne répond pas sous dix secondes, le panneau reste ouvert pour réessayer ou copier les coordonnées. Après une ouverture acceptée, la fermeture du panneau laisse la fiche dans la pile de navigation. Si le système tue le processus en arrière-plan, la reprise sur cette fiche n’est pas garantie.

## Préparation des photos à la soumission (M05-B)

La galerie permet une sélection multiple. L’appareil photo ajoute une prise à la fois. La première photo sert de couverture. Avant l’envoi, le contributeur peut agrandir, déplacer ou retirer chaque image. Les photos sont facultatives.

Après le redimensionnement demandé au sélecteur natif, l’application contrôle les fichiers reçus, redresse les images et produit des JPEG sans EXIF en dehors du fil d’affichage. Elle ignore les doublons identiques après conversion et indique les fichiers écartés. Le serveur contrôle indépendamment la liste ordonnée, les dimensions, le poids et le décodage de chaque fichier avant d’enregistrer la proposition. Configurer PHP et le serveur HTTP pour accepter cinq fichiers de 5 Mio plus l’enveloppe multipart. Une limite de requête trop basse peut bloquer un lot valide avant Laravel.

Pendant l’ouverture du sélecteur, le téléphone conserve les images préparées dans son cache privé. Le stockage sécurisé contient les empreintes, le nom, l’adresse, le point et le compte associé. À la réouverture du formulaire sur le même serveur, une seule reprise est possible pendant une heure pour le même compte. Le délai limite la reprise, le nettoyage intervient à la lecture ou au retour du sélecteur. Le système peut avoir purgé le cache. Android peut restituer une sélection interrompue, iOS peut nécessiter de sélectionner à nouveau. L’utilisateur doit reconfirmer l’entrée et vérifier la signature avant l’envoi.
