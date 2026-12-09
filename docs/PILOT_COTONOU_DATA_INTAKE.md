# Registre d'intégration des données - Cotonou

## Première collecte

Seize candidates ont été identifiées dans OpenStreetMap par une recherche Nominatim. Elles couvrent notamment les secteurs Zongo, Agontikon, Sainte Rita, Zogbohouè, Avotrou, Cadjèhoun, Dantokpa et Segbeya.

Cette candidate est conservée dans `docs/data/cotonou_candidates.csv` avec ses coordonnées, sa référence OpenStreetMap et le statut `a_verifier`.

Elles ne sont pas encore injectées dans le seeder public et n'apparaissent pas dans l'application. Cette décision protège la qualité du pilote : une présence dans une source cartographique ne remplace pas une vérification de terrain ou une confirmation par un responsable local.

## Procédure avant publication

1. Vérifier le lieu sur place ou auprès d'une personne responsable.
2. Confirmer le nom et la position.
3. Vérifier que la fiche ne fait pas doublon avec une autre mosquée.
4. Vérifier les droits associés aux photos et aux informations complémentaires.
5. Enregistrer la date et le mode de vérification.
6. Importer uniquement les fiches validées.
7. Conserver la source OpenStreetMap et son attribution lorsque la donnée en est dérivée.

## Import contrôlé

Depuis le dossier `backend`, la commande suivante analyse le registre sans modifier les fiches publiques :

    php artisan pilot:import-candidates

L'import réel nécessite explicitement le statut `verified` et l'option suivante :

    php artisan pilot:import-candidates --publish-verified

Les candidates actuellement présentes sont toutes `a_verifier`; la commande importe donc volontairement zéro fiche publique.

## Prochaine action terrain

Le pilote doit obtenir une confirmation locale de cette première candidate et identifier progressivement d'autres mosquées de Cotonou. Les contributions recueillies par l'application pourront ensuite être traitées par le workflow de modération déjà en place.
