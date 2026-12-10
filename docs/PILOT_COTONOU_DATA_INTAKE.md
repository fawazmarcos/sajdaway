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

## Homonymes et réimport

Chaque ligne vérifiée doit posséder une référence de source stable et propre au lieu. Une référence déjà importée est ignorée, même après archivage. Une position identique déclenche une demande de vérification manuelle. Le réimport ne sert plus à modifier une fiche existante. Un nom identique à une autre position ne suffit pas à bloquer une ligne vérifiée. Contrôler aussi les lieux voisins avant de marquer une ligne comme vérifiée, car le CSV ne passe pas par la file de modération.

## Dossier examiné par le modérateur

Pour ce registre OSM, renseigner `verified_on` (date réelle au format AAAA-MM-JJ), `approval_reference` (référence de la décision signée dans le dossier privé) et `rights` (`ODbL-1.0`). Conserver le nom du vérificateur, les preuves et l’accord éventuel du photographe dans le dossier privé. Le modérateur contrôle ce dossier avant de marquer une ligne `verified`. La commande vérifie la présence des champs et le format du lien OSM ; elle ne peut authentifier un accord humain. Les notes libres et la référence de décision restent hors de la fiche publique. Ce registre importe des renseignements sur le lieu. Les photos passent par le parcours de modération des médias.

Lancer d’abord la simulation sur le fichier examiné. Une ligne vérifiée incomplète fait échouer tout le contrôle avant écriture. L’import explicite utilise la date de constat et conserve l’attribution OSM. Archiver la version exacte du registre approuvé avec la décision. Ces règles concernent le lot pilote dérivé d’OSM ; les propositions mobiles restent ouvertes dans tous les pays.
