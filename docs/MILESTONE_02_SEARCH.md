# Jalon 2 - Première expérience visible de recherche

## Résultat

SajdaWay dispose maintenant d'une première expérience fonctionnelle de consultation des mosquées du pilote de Cotonou.

## Backend

Le backend expose une API publique versionnée :

- GET /api/v1/mosques
- POST /api/v1/mosques/nearby
- GET /api/v1/mosques/{mosque}

La recherche peut être filtrée par ville, texte et rayon géographique. Les réponses publiques ne contiennent que les fiches publiées. Une fiche non publiée est inaccessible par l'API publique.

Les coordonnées sont actuellement stockées comme latitude et longitude afin de maintenir un démarrage local peu coûteux. Le calcul de distance est isolé dans le contrôleur pour permettre son remplacement par une requête PostGIS lorsque la base de production sera sélectionnée.

## Données de démonstration

Trois fiches explicitement identifiées comme données de démonstration sont disponibles à Cotonou : centre, Zongo et Akpakpa. Elles ne doivent pas être présentées comme une base officielle vérifiée. Elles servent uniquement à tester le parcours et seront remplacées ou complétées par des données validées pendant le pilote.

## Mobile

L'application Flutter permet :

- d'ouvrir l'expérience de recherche centrée sur Cotonou ;
- de rechercher une mosquée par texte ;
- de consulter la liste des résultats ;
- d'ouvrir le détail d'une mosquée ;
- de voir sa position sur une carte ;
- de gérer le chargement, l'absence de résultat, l'erreur et la nouvelle tentative.

L'URL de l'API est configurable au démarrage avec la variable Flutter SAJDAWAY_API_URL.

La carte utilise actuellement une configuration de démonstration basée sur des tuiles OpenStreetMap. Le fournisseur cartographique et ses conditions d'utilisation devront être validés avant toute publication publique.

## M03-A · Recherche de proximité

La recherche manuelle de Cotonou reste disponible sans permission. « Autour de moi » ouvre le choix du rayon. Le GPS est sollicité après confirmation. L’application garde le point en mémoire pour la recherche et permet de le renouveler à la demande. Les choix sont 1, 2, 5, 10, 20 et 50 km. Le rayon initial mobile est de 5 km. « Sans GPS » efface le point de recherche et conserve le texte saisi. Les distances indiquées sont à vol d’oiseau. La précision fournie par le téléphone est affichée séparément.

### Contrat public

Le mobile utilise POST /api/v1/mosques/nearby avec un corps JSON pour garder les coordonnées hors de l’URL. Aucun jeton requis. Ne pas consigner le corps des requêtes de localisation dans les outils de supervision. Exemple avec un point fictif.

```json
{"latitude":6.37,"longitude":2.42,"radius_km":5,"city":"Cotonou","search":"Zongo"}
```

Les deux coordonnées sont obligatoires sur cette route, avec latitude entre −90 et 90, longitude entre −180 et 180. Le rayon facultatif accepte 0,1 à 50 km et vaut 10 km par défaut côté serveur. Les filtres city et search sont facultatifs. Le second porte sur le nom et l’adresse. GET /api/v1/mosques reste disponible pour les clients existants. Fournir un rayon exige une position.

Une réponse 200 contient un tableau data de fiches publiées, éventuellement vide. Chaque distance_km est arrondie au centième après filtrage et tri sur la distance réelle. À égalité, l’identifiant croissant départage les résultats. Sans point de référence, distance_km vaut null. Les erreurs de validation donnent 422 et le dépassement de la limite de 60 requêtes par minute donne 429.

La base présélectionne les candidats par latitude et, quand le cadre géographique le permet, par longitude. Le serveur applique ensuite la formule de Haversine avant de charger les signatures. Le contrat de pagination de M03-B s’applique également à cette recherche.

## M03-B · Ville, zone et pagination

Le bouton de ville ouvre les suggestions issues des fiches publiées. La sélection réinitialise la recherche, la zone et le GPS. Le pilote ouvre toujours Cotonou et les propositions restent limitées à cette ville. Pour explorer ailleurs, ouvrir la carte, la déplacer puis toucher « Rechercher dans cette zone ». Cette action garde le texte et remplace les filtres de ville et de proximité par le cadre visible. Retirer la zone rétablit la ville. Les mouvements seuls ne déclenchent aucune recherche de mosquées.

Les repères proches sont regroupés en fonction du zoom. Toucher le compteur ouvre les fiches correspondantes. La carte et la liste partagent uniquement les pages chargées. La première requête charge jusqu’à 20 mosquées. Dans la liste, descendre à moins de trois quarts d’écran de la fin déclenche le chargement de la page suivante. « Voir plus » permet aussi de la demander manuellement, notamment en mode carte. Le dernier curseur vide arrête la pagination. Une panne conserve les résultats et permet une nouvelle tentative au même curseur. Un changement de recherche rend les anciennes réponses inapplicables.

### API publique v1

- `GET /api/v1/mosques/cities?search=Porto` renvoie jusqu’à 30 couples distincts city et country dans data, par préfixe de ville facultatif. Préciser la saisie pour réduire les suggestions.
- `GET /api/v1/mosques?city=Cotonou&country=B%C3%A9nin` sélectionne une ville et un pays exacts. Avec city seul, le filtre historique par fragment reste actif.
- `POST /api/v1/mosques/area` accepte en JSON les quatre limites de la carte. Exemple de demande pour la première page.

```json
{"south":6.35,"north":6.40,"west":2.38,"east":2.46,"per_page":20}
```

Les bords sont inclus. Le nord doit dépasser le sud. Un ouest supérieur à l’est désigne une zone qui traverse le méridien de 180°. Les coordonnées GPS et le rayon sont incompatibles avec le cadre. Le texte search peut compléter ces filtres.

La liste, la proximité et la zone renvoient 20 fiches par défaut. Le paramètre per_page accepte de 1 à 50. Pour poursuivre, renvoyer la valeur opaque de meta.next_cursor dans cursor avec les mêmes filtres et la même méthode. Une valeur null termine la recherche. Changer les critères impose de repartir sans curseur. Les anciens clients qui ignorent ce champ ne verront que la première page.

Le tri utilise le nom puis l’identifiant, ou la distance au millimètre puis l’identifiant en proximité. Une recherche n’est pas un instantané. Actualiser pour voir les nouvelles publications antérieures au curseur ou les modifications de tri. La réponse 200 conserve data, avec meta en complément. Les erreurs de validation ou de curseur donnent 422, la limitation de débit donne 429.

Appliquer `php artisan migrate` avant mise en service. La migration ajoute les index mosques_area et mosques_directory. Son annulation retire uniquement ces deux index.
