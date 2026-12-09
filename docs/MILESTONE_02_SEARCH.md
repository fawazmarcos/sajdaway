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

La base présélectionne les candidats par latitude et, quand le cadre géographique le permet, par longitude. Le serveur applique ensuite la formule de Haversine avant de charger les signatures. La pagination et la recherche hors de Cotonou restent au programme de M03-B.
