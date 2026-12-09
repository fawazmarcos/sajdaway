# Définition de terminé

Un module est clos quand l’utilisateur peut accomplir le parcours convenu, que l’équipe peut le reproduire et que le porteur du produit l’a accepté. Un test automatisé réussi ne valide que le comportement qu’il exerce.

## Avant de commencer

- [ ] Un seul module est actif. Son objectif, ses éléments de backlog, ses exclusions et ses dépendances sont inscrits au [registre](SPRINT_TRACKING.md).
- [ ] Les règles métier, droits, états d’échec, données nécessaires et critères d’acceptation sont connus. Toute décision qui modifie le contrat produit est validée.
- [ ] Les scénarios du [plan de tests](TEST_PLAN.md) et l’environnement isolé sont prêts.

## Avant de présenter le résultat

- [ ] Chaque élément du périmètre possède un résultat observable, une preuve datée et un responsable de vérification.
- [ ] Le parcours complet fonctionne avec son backend, ses données et ses effets associés. Les dépendances externes simulées sont nommées et vérifiées séparément avant de revendiquer une intégration réelle.
- [ ] Les droits sont vérifiés côté serveur, y compris pour un autre utilisateur. Les données privées et secrets sont absents des écrans publics, journaux, fixtures et commits.
- [ ] Les validations, conflits, répétitions, interruptions et reprises préservent l’intégrité. Les effets externes se produisent uniquement après succès.
- [ ] Sur chaque écran concerné, chargement, vide, erreur, nouvelle tentative, annulation et succès sont compréhensibles. La saisie utile est conservée, les doubles envois sont empêchés.
- [ ] La recette visuelle couvre petit écran, textes agrandis, clavier, contraste et navigation. Les fonctions matérielles sont vérifiées sur les appareils ciblés.
- [ ] Les tests métier, de refus et de régression passent. Formatage, analyse statique et CI du commit livré sont contrôlés.
- [ ] Les contrats API, configurations, procédures de reprise et consignes de recette sont à jour. Une migration comporte un retour arrière vérifié.
- [ ] Le diff a été relu. Le commit est poussé, son identifiant distant confirmé et les preuves reliées à cette version.

## Décision de revue

Pour chaque case, inscrire la preuve ou justifier explicitement la non-applicabilité. Un test impossible à exécuter reste à faire. Une anomalie qui invalide un critère maintient le module ouvert. Une amélioration hors périmètre rejoint le backlog avec sa justification.

Le bilan contient les identifiants livrés, le résultat des tests, les anomalies restantes, la décision du porteur du produit et la prochaine étape proposée. Après validation, le responsable technique met à jour le registre. Le démarrage suivant attend le feu vert. Une régression critique rouvre le module concerné et suspend le reste.
