# Jalon 2 - Première expérience visible de recherche

## Résultat

SajdaWay dispose maintenant d'une première expérience fonctionnelle de consultation des mosquées du pilote de Cotonou.

## Backend

Le backend expose une API publique versionnée :

- GET /api/v1/mosques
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

## Vérifications

- Pint Laravel : réussi ;
- tests Laravel : 5 tests réussis ;
- analyse Flutter : aucune erreur ;
- tests Flutter : réussis ;
- données de démonstration seedées localement ;
- routes API enregistrées ;
- aucun secret ajouté au dépôt.

## Limites connues

Cette première tranche ne comprend pas encore :

- la géolocalisation réelle de l'utilisateur ;
- l'ajout d'une mosquée ;
- l'authentification ;
- les photos ;
- la modération ;
- les notifications email métier ;
- la pagination et l'optimisation PostGIS de production.

Ces éléments appartiennent au Jalon 3.

