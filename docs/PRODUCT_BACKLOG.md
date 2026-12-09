# Backlog produit — SajdaWay

Les éléments sont ordonnés par module puis par dépendance. P0 bloque la reprise fiable ou la sécurité des données. P1 doit être accepté avant clôture du module indiqué. P2 est une évolution hors pilote à cadrer. Tous les éléments ci-dessous restent ouverts. Les identifiants T renvoient au [plan de tests](TEST_PLAN.md).

| ID | Priorité | Résultat pour l’utilisateur ou l’équipe | Acceptation observable | Test |
|---|---|---|---|---|
| M01-01 | P0 | Démarrer depuis un dépôt propre | Dépendances, clé éphémère, dossiers Laravel et configuration locale documentés. Tests réussis sans fichier privé préexistant. | T01 |
| M01-02 | P0 | Reproduire la version mobile examinée | Changements locaux relus, médias et fichiers verrouillés inclus, aucun secret. Même résultat depuis le commit distant. | T01 |
| M01-03 | P0 | Garantir une décision cohérente | Une décision admissible gagne. Nouvelle décision incompatible refusée sans écriture. Aucune fiche publique résiduelle après retrait autorisé. | T02 |
| M01-04 | P0 | Résister à une panne de stockage | Échec simulé sur la deuxième photo sans publication partielle, fichier orphelin ni avis de succès. | T02 |
| M01-05 | P1 | Séparer test, pilote et production | Adresse API explicite, transport sûr hors développement, configuration de file et logs vérifiés. Environnement neuf reproductible. | T01 |
| M02-01 | P1 | Retrouver sa session et se déconnecter | Inscription, connexion, relance, expiration, retour à la saisie et révocation testés avec deux comptes. | T03 |
| M02-02 | P1 | Protéger les comptes | Limites sur les tentatives, durée et révocation des jetons définies, récupération d’accès vérifiée et erreurs discrètes. | T03 |
| M02-03 | P1 | Maîtriser son identité | Modifier ses préférences et son pseudonyme. Une personne extérieure ne voit jamais les données privées. | T03 |
| M03-01 | P1 | Trouver une mosquée proche | Consentement, distance, rayon, tri, liste et carte concordent. Un refus conserve la recherche manuelle. | T04 |
| M03-02 | P1 | Chercher ailleurs | Changement de ville ou de zone, pagination sans perte, état vide, reprise réseau et requêtes concurrentes vérifiés. | T04 |
| M04-01 | P1 | Savoir si la fiche est fiable | Actualiser la fiche à l’ouverture. Afficher la date connue et uniquement les médias validés. Gérer le retrait. | T05 |
| M04-02 | P1 | Rejoindre la bonne entrée | Destination contrôlée sur iOS et Android, erreur compréhensible si aucune app ne peut ouvrir le lien. | T05 |
| M05-01 | P1 | Proposer le lieu exact | Repère confirmé, précision visible, refus et reprise des permissions, alerte de proximité avant dépôt. | T06 |
| M05-02 | P1 | Partager des images autorisées | Caméra, sélection, retrait et réception Laravel vérifiés. Métadonnées sensibles supprimées et accès privé avant décision. | T06 |
| M05-03 | P1 | Choisir sa visibilité et suivre sa proposition | Anonyme par défaut, pseudonyme et public contrôlés. Suivi personnel, motif de correction et nouvelle soumission sans doublon. | T07 |
| M06-01 | P1 | Signaler une anomalie | Six motifs, annulation sans perte, cible explicite y compris une photo, réponse aux erreurs et suivi de la décision. | T08 |
| M07-01 | P1 | Accéder à un espace réservé | Authentification web, protection CSRF et contrôles de rôle sur chaque action. Aucun accès opérateur dans Flutter. | T09 |
| M07-02 | P1 | Examiner les cas en attente | Files paginées, preuves et photos privées, décision motivée, retrait, historique et conflit entre opérateurs. | T09 |
| M08-01 | P1 | Recevoir les avis attendus | Dépôt et signalement vers les modérateurs, décisions vers le contributeur, aucun détail privé superflu. | T10 |
| M08-02 | P1 | Reprendre après une panne | File surveillée, échec observable et reprise sans double avis pour une même décision. | T10 |
| M09-01 | P1 | Administrer les accès et zones | Droits distincts, changement de rôle tracé, configuration du territoire et absence de fuite entre zones. | T11 |
| M10-01 | P1 | Constituer un jeu pilote fiable | Chaque fiche ouverte dispose d’une source, d’une vérification datée et de droits documentés. Démonstrations exclues. | T12 |
| M10-02 | P1 | Décider du lancement | Tests terrain, coût cartographique, politique de confidentialité, conditions, sauvegarde et restauration validés. | T12 |
| PLUS-01 | P2 | Revendiquer une fiche | Définir les preuves, les litiges et la révocation sans confondre identité du responsable et vérification du lieu. | À cadrer |

## Arbitrages à préparer avant le module concerné

- M01 doit distinguer archivage d’une proposition et retrait d’une fiche publiée. Recommandation technique pour la revue initiale, limiter les décisions aux propositions en attente et traiter un retrait par une action séparée, tracée.
- M02 doit préciser la durée de session et le comportement hors connexion. La suppression locale ne suffit pas à garantir la révocation distante.
- M06 doit trancher la portée de « tout utilisateur » dans les exigences. Aujourd’hui le signalement exige une session. Conserver ce comportement jusqu’à décision produit.
- M10 doit établir les seuils de précision, de couverture et de coût avant la collecte, sans déduire un objectif du nombre de candidats disponibles.
