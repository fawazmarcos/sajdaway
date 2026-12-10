# SajdaWay — Feuille de route de consolidation

**9 décembre 2026 · Cotonou, Bénin · Revue de l’existant**

Le pilote doit permettre à une personne de trouver un lieu de prière fiable et de contribuer sans exposer son identité contre son gré. La consultation reste gratuite et publique. Chaque proposition attend une décision avant publication. La modération est réservée au web. Le pilote ne doit pas présenter les démonstrations comme des lieux vérifiés.

Le [cadrage produit](PRODUCT_REQUIREMENTS.md) reste la référence fonctionnelle. Le présent document fixe l’ordre d’exécution et le [registre de sprint](SPRINT_TRACKING.md) indique le seul travail actif. Les anciennes [phases](DEVELOPMENT_ROADMAP.md) et le [plan Scrum](SCRUM_DEVELOPMENT_PLAN.md) conservent l’historique des décisions. En cas d’écart de statut, consulter le registre.

## Ordre et résultats attendus

| Ordre | Module | Constat au 9 décembre | Preuve attendue à la clôture |
|---|---|---|---|
| M01 | Fondations | Installation propre en échec, intégrité de publication en défaut, écart Git | Une copie propre démarre et passe les contrôles. Une décision répétée ou échouée laisse des données cohérentes. |
| M02 | Authentification et compte | Session locale restaurée, durcissement incomplet | Deux utilisateurs isolés, reprise et révocation prouvées, identité maîtrisée. |
| M03 | Découverte | Recherche locale par texte et carte | Recherche autour de soi ou par zone, distances et repli sans GPS. |
| M04 | Fiche et itinéraire | Fiche issue de la liste, illustrations et lien externe | Fiche à jour, média approuvé ou absence explicite et destination exacte. |
| M05 | Contribution | Position et photos implémentées en partie | Dépôt sans doublon, choix d’identité, suivi et correction possibles. |
| M06 | Signalement | Formulaire et API présents | Un problème transmis reste traçable et une seule décision est retenue. |
| M07 | Modération web | Recette technique locale validée en M07-F | Un modérateur traite les deux files sur le web avec historique et droits vérifiés. |
| M08 | Communications | Recette locale des communications et des reprises validée | Chaque événement attendu est livré au bon destinataire ou repris après échec. |
| M09 | Administration et territoires | Recette technique locale des rôles et territoires validée | Rôles administrables, territoires configurables et accès cloisonnés. |
| M10 | Pilote | 16 candidats à vérifier | Recette terrain documentée, données fiables et décision de lancement explicite. |

Le registre de sprint indique les étapes clôturées et les travaux en cours. Les constats du tableau reprennent aussi les observations historiques de la revue initiale.

## Dépendances et limites

Pour terminer chaque module, on inclut le contrat dont il dépend. M01 sécurise l’intégrité de la publication existante. M04 utilise une fiche de test avec un média autorisé. M05 et M06 vérifient les décisions par API et les événements de notification avant de fermer leurs parcours. M07 réalise l’interface opérateur. M08 vérifie la livraison et l’exploitation de la file. Une dépendance manquante bloque le module courant jusqu’à résolution.

SajdaWay accepte une première proposition dans toute ville du monde. Cotonou est la ville de collecte du pilote. Une ville sans équipe locale relève de la modération administrative mondiale. Les revendications par les responsables sont conservées dans le [backlog](PRODUCT_BACKLOG.md) après le pilote. Le choix du fournisseur cartographique et la cible PostgreSQL/PostGIS restent à qualifier en fonction des mesures et du coût. Aucune migration n’est décidée par cet audit.

## Pilotage

Le responsable technique prépare le périmètre, le code, les tests et les preuves. Le porteur du produit valide le résultat et autorise le démarrage suivant. Un module peut comporter plusieurs étapes significatives. Un blocage est inscrit dans le registre avec la preuve attendue. Chaque revue applique la [définition de terminé](DEFINITION_OF_DONE.md), le [plan de tests](TEST_PLAN.md) et le [registre des risques](TECHNICAL_DEBT.md).
