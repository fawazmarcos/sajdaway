# Pilote SajdaWay · décision du 10 décembre 2026

**Ouverture publique différée.** Les 16 candidats du registre sont en attente de vérification. Aucune fiche issue de ce lot ne dispose d’une décision de publication documentée. La recette porte sur Cotonou, ville choisie pour les visites. Les contributions restent ouvertes partout dans l’application.

| Critère | Preuve disponible | Condition de clôture |
|---|---|---|
| Données fiables | La simulation du registre retourne zéro fiche admissible. Les tests contrôlent la date, la source, l’absence de notes privées et le réimport après archivage. | Pour chaque fiche retenue, joindre le relevé de l’entrée, les droits et la référence de décision du modérateur. |
| Recherche sur place | Le parcours mobile mondial et sa publication après examen ont été exercés en environnement local. | Effectuer les trajets depuis les trois points de départ prévus dans le carnet. Consigner les refus de permission, les zones vides, la précision à l’entrée et les écarts. |
| Modération et courriels | La file locale compte zéro travail en retard, en échec ou à rapprocher au contrôle. | Suivre un dépôt réel autorisé jusqu’à la carte et confirmer le courriel reçu ainsi que le délai de traitement. |
| Carte et budget | Le mobile demande les tuiles standard à OpenStreetMap. Le service est fourni sans garantie de disponibilité. | Mesurer une sortie réelle et approuver le plafond mensuel et la solution en cas de saturation. |
| Information du public | La page web publique `/informations` est liée depuis la connexion, l’inscription et le compte. | Confirmer l’éditeur, le contact pour les droits, les durées de conservation et la procédure de traitement des demandes. Relire la version destinée au public. |
| Reprise | Restauration locale isolée de 21 tables SQLite ; intégrité et relations vérifiées. Aucun original référencé dans cette base. Un essai distinct avec média vérifie aussi l’échec si le fichier manque. | Rejouer depuis une sauvegarde indépendante sur l’hébergement retenu, avec les clés nécessaires et un original autorisé. Chronométrer la reprise. |

## Reproduire les contrôles

Depuis la racine du dépôt, exécuter `python3 scripts/rehearse-sqlite-restore.py` avec Python 3.11 ou supérieur. Le script réalise une sauvegarde SQLite en lecture seule, copie les originaux privés et restaure le tout dans un répertoire temporaire. Il compare les empreintes, les références aux photos et l’intégrité relationnelle. Le jeu temporaire est supprimé à la fin. Le test `python3 scripts/test_rehearse_sqlite_restore.py` exerce la présence puis la perte d’un original.

Pour une reprise d’exploitation, suspendre les écritures et les workers lors de la capture commune de la base et des médias, sauvegarder hors de l’hôte dans un espace chiffré à accès restreint et conserver la clé applicative dans le gestionnaire de secrets. Restaurer d’abord dans une instance isolée, avec envoi des courriels désactivé. Vérifier une connexion, une fiche, une image approuvée et la file avant toute remise en service. Utiliser une sauvegarde native PostgreSQL si ce moteur est déployé.

Depuis `backend`, exécuter `php artisan pilot:import-candidates` et `php artisan mail:status`. Le seeder de démonstration s’exécute uniquement en environnement local ou de test. Lors d’une reprise d’une ancienne base, le modérateur doit contrôler les fiches déjà publiées et retirer les démonstrations avant ouverture.

## Mesurer le coût de la carte

Sur le téléphone de recette, relever le nombre de consultations, de requêtes de tuiles et d’octets pour une première ouverture, une seconde ouverture du même quartier et un déplacement. Inclure les échecs. Conserver les totaux agrégés. Estimer les requêtes mensuelles en multipliant les requêtes observées par consultation par le nombre de consultations mensuelles prévues. Chiffrer séparément l’hébergement, les médias, les sauvegardes et tout fournisseur cartographique envisagé. Un échantillon vide ne permet pas d’estimer un coût nul.

Les tuiles standard exigent notamment attribution, identification de l’application et respect du cache ; le téléchargement massif et le préchargement hors ligne y sont interdits. Consulter la [politique des serveurs de tuiles](https://operations.osmfoundation.org/policies/tiles/) et les [conditions d’attribution](https://www.openstreetmap.org/copyright).

## Prochaine revue

Le référent terrain remet les relevés et les anomalies au modérateur. Celui-ci rapproche chaque preuve du registre et motive chaque décision. Le responsable du pilote valide les mesures de coût, la notice publique et la reprise sur l’hébergement cible. Reporter alors ici la date, le périmètre autorisé, les réserves éventuelles et la décision signée.
