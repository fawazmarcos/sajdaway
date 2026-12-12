# Registre des sprints

## SC-00 · Audit de consolidation · 9 décembre 2026

**État actuel — revue produit attendue.** Le travail d’audit est réalisé. Aucun module fonctionnel n’est en développement. Le prochain démarrage proposé est M01, sur feu vert du porteur du projet.

L’objectif était de déterminer ce qui existe réellement, de vérifier les contrôles disponibles et d’ordonner le travail restant. L’audit couvre les exigences, les documents historiques, les routes et traitements Laravel, les migrations, les parcours et tests Flutter, les notifications, le workflow CI, les données candidates et le statut Git. Il ne constitue ni un audit de sécurité exhaustif ni une validation sur le terrain.

### Résultats observés

| Contrôle | Environnement et résultat | Interprétation |
|---|---|---|
| Référence Git avant rédaction | HEAD et dépôt distant main à 96930bb | Les modifications Flutter locales ne figurent pas toutes dans cette référence. |
| Composer et Pint | PHP 8.4.8, Composer 2.8.1, validation stricte et formatage réussis | Le workflow prévoit PHP 8.3. Aucune équivalence de CI revendiquée. |
| Laravel sur poste configuré | SQLite en mémoire, courrier simulé, 11 tests réussis et 53 assertions | Les tests nominaux passent dans le contexte local. |
| Laravel sur extraction Git | 10 sur 11 puis 11 sur 11 après préparation manuelle | D01 reste ouvert. |
| Flutter local | Flutter 3.44.4, 15 fichiers déjà formatés, analyse sans anomalie, 12 tests réussis | Le client local couvre davantage de scénarios que la version distante. |
| Publication et archivage | 200, 200 puis 500 sur une même proposition isolée | D03 reproduit. La fiche reste publique après archivage. |
| Candidats de Cotonou | 16 lignes a_verifier dans le CSV, aucune verified | Ce décompte ne mesure pas la couverture réelle de la ville. |

Aucune écriture métier dans la base du pilote, aucun envoi de courrier externe, aucune migration de production. Les essais de publication ont été réalisés en mémoire. Le contrôle terrain, les appareils réels, le transport SMTP, les tests de charge et la CI distante restent distincts de ces résultats.

### Livrables de revue

- [Feuille de route](PROJECT_ROADMAP.md) et [backlog priorisé](PRODUCT_BACKLOG.md)
- [Définition de terminé](DEFINITION_OF_DONE.md) et présent registre
- [Anomalies et risques](TECHNICAL_DEBT.md) et [plan de tests](TEST_PLAN.md)

### Rétrospective

Le précédent découpage a permis de rendre des écrans visibles sans prouver les transitions entre modules. Les tests de session ont été ajoutés après découverte d’une reconnexion inutile. Les tests de publication couvraient surtout le cas nominal. Désormais chaque revue exige un parcours transversal, un refus et une reprise après échec, avec les preuves de la version effectivement livrée.

## SC-01 · M01 Fondations · Proposé, non démarré

**Objectif de sprint.** Rendre le socle reproductible et protéger la publication contre les rejouements et les échecs partiels. Responsable technique chargé de l’exécution et de la preuve. Arbitrage et validation par le porteur du produit.

| Étape groupée | Périmètre | Démonstration de fin d’étape | État |
|---|---|---|---|
| A · Installation et référence Git | M01-01, M01-02, M01-05 | Depuis un répertoire neuf, démarrer le client et l’API sans secret du poste. Fournir le commit distant et le résultat CI. | En attente du feu vert |
| B · Intégrité des décisions | M01-03, M01-04 | Montrer la régression D03 corrigée, le refus du rejeu et la récupération après panne du stockage. | Après revue A et arbitrage sur le retrait |

M01 restera actif jusqu’à validation de T01, T02 et de la définition de terminé. La prochaine étape après A est B, sans démarrage automatique. M02 à M10 restent en attente, y compris l’interface web.

## Format des prochains bilans

Inscrire l’objectif, les identifiants retenus, les preuves datées, le commit livré, les écarts et leur responsable, puis la décision de revue. Conserver les anciens bilans. Signaler explicitement le prochain résultat démontrable et attendre l’accord avant de le commencer.

## SC-01 · Étape A · Exécution du 9 décembre 2026

Le porteur du projet a autorisé M01-A. Cette entrée remplace le statut prévisionnel ci-dessus. M01 reste le seul module actif. Le périmètre couvre M01-01, M01-02 et M01-05. L’étape B reste en attente.

Les journaux du [contrôle précédent](https://github.com/fawazmarcos/sajdaway/actions/runs/48315111060) montrent un conflit PHP 8.3 avec les versions Symfony verrouillées et une dérive de Flutter stable. La CI cible désormais PHP 8.4 avec GD et Flutter 3.44.4. Les fichiers de verrouillage sont conservés. La clé de test est générée pour le processus. Les répertoires nécessaires à Laravel sont suivis sans leurs données.

Sur une extraction vierge, le script de première installation a appliqué les migrations et le worker a quitté la file vide. Une seconde exécution a refusé de remplacer la configuration. Composer et Pint passent. Laravel valide 11 tests et 53 assertions. Flutter valide 14 tests, dont les restrictions de transport de l’API. Les changements du parcours contributeur sont intégrés au dépôt sans déclarer M02 à M06 clos.

La preuve distante à retenir est le résultat de la [CI du dépôt](https://github.com/fawazmarcos/sajdaway/actions/workflows/ci.yml) associé au commit de livraison. La prochaine revue concerne D03 et D04, sans modification des décisions métier pendant A.

## SC-01 · Étape B · Revue du 9 décembre 2026

**M01 en attente de validation produit.** L’étape A a été livrée avec [8a1d6eb](https://github.com/fawazmarcos/sajdaway/actions/runs/48354172727). Pour B, les cinq premiers tests de régression échouaient avant correction. Les sept tests dédiés passent désormais, soit 18 tests Laravel et 105 assertions au total.

Deux processus PHP distincts ont chargé la même proposition pending et attendu une barrière commune avant d’appeler la revue sur une base SQLite temporaire. Les deux essais donnent un succès, un conflit 409 et une seule fiche, avec un opérateur gagnant différent à chaque essai. Les tests HTTP couvrent le rejeu, le retrait et les refus. La concurrence reste à requalifier si le moteur change.

Le retour arrière puis la réapplication de la migration ont réussi sur base isolée. Sur la base locale sauvegardée, les trois fiches sont inchangées après ajout des colonnes. Aucun import ni envoi SMTP. Le contrôle des courriels porte sur le déclenchement après validation de transaction. La remise et la reprise de file relèvent de M08.

Après validation, proposer M02-01 pour le cycle complet de session et les contrôles entre comptes. Aucun démarrage automatique.

## SC-02 · M02-A · 9 décembre 2026

M01 est clôturé avec l’accord du porteur du projet. La [CI de M01-B](https://github.com/fawazmarcos/sajdaway/actions/runs/48356729585) valide les deux applications. M02 devient le seul module actif.

M02-A couvre M02-01 et la partie sécurité des sessions de M02-02. Le pilote utilise des sessions de 30 jours sans prolongation automatique. L’ancienne session mobile reste utilisable si Laravel la reconnaît. L’accès au compte est disponible sur l’accueil. La reprise d’un formulaire expiré exige le même compte et une nouvelle confirmation de l’envoi.

Sur une base SQLite temporaire, deux comptes ont été inscrits et connectés par HTTP. Après le dépôt de A, la liste personnelle de A contenait une contribution et celle de B était vide. La déconnexion de A a donné 401 sur la consultation de sa session et 200 pour B. Aucun compte du pilote n’a été modifié par ce scénario. Les suites locales comptent 23 tests Laravel (152 assertions) et 19 tests Flutter. Les refus d’accès et limites sont testés côté serveur. Les pannes réseau et le stockage sécurisé sont simulés dans les tests Flutter.

M02 reste ouvert. Étape proposée après revue de A, M02-B pour le profil, les choix d’identité, la modification et la récupération du mot de passe. La recette matérielle complète et la revue de clôture relèvent de M02-C.

## SC-02 · M02-B · 9 décembre 2026

Le compte mobile permet de modifier le nom, le pseudonyme et la signature proposée. Chaque dépôt reste anonyme sauf activation explicite. Le changement de mode retire les signatures antérieures, y compris sur les propositions en attente. Modifier le texte sans changer de mode actualise les fiches signées. Le changement et la récupération du mot de passe ferment les sessions mobiles du compte.

Les 28 tests Laravel (202 assertions) et les 22 tests Flutter passent en local. La migration additive a été appliquée en local. Le simulateur iPhone 17 Pro Max a reçu la nouvelle version. Le verrouillage du Mac a empêché la revue visuelle interactive.

M02 reste ouvert. Proposer M02-C pour la recette sur appareil, le contrôle de la réception du courriel et la revue de clôture avant tout autre module.

## SC-02 · M02-C · 9 décembre 2026

La [recette technique et les six captures](RECETTE_MOBILE_CONTRIBUTEUR.md#m02-c--9-décembre-2026) couvrent M02-01 à M02-03. Deux corrections sont protégées par des tests. Un échec de révocation laisse passer les autres comptes. Afficher le nouveau mot de passe conserve la preuve d’identité masquée. Les 28 tests Laravel (202 assertions) et les 25 tests Flutter passent en local, ainsi que le formatage et l’analyse Dart.

La réception SMTP est confirmée sur une file isolée. La reprise hors ligne utilise une panne injectée. M02 reste ouvert pour la recette physique iOS et Android et l’acceptation du porteur. M03-01, recherche de proximité, attend cette décision.

## SC-03 · M03-A · 9 décembre 2026

Le feu vert du porteur permet de passer de M02 à M03. Les contrôles sur appareils physiques de M02 restent inscrits dans la recette mobile. M03 est le seul module actif.

M03-01 couvre la recherche de proximité sur demande à Cotonou. La [recette T04](TEST_PLAN.md#t04--proximité-à-cotonou--9-décembre-2026) distingue tests automatisés, rendu sur simulateur et vérifications sur place. La prochaine étape proposée est M03-B, recherche par zone et pagination synchronisée entre liste et carte. Attendre le feu vert.

## SC-03 · M03-B · 9 décembre 2026

M03-02 est livré pour la recherche par ville et par cadre de carte, le chargement progressif et la reprise réseau. La [recette](TEST_PLAN.md#t04--recherche-par-ville-et-zone--9-décembre-2026) couvre les données fictives en environnement isolé. Les 36 tests Laravel (243 assertions) et les 34 tests Flutter passent localement. Le contrat est documenté dans le [jalon de recherche](MILESTONE_02_SEARCH.md).

M03 reste ouvert. Proposer M03-C, recette complète de la recherche et revue de clôture, avant tout démarrage de M04.

## SC-03 · M03-C · 9 décembre 2026

La [revue de clôture](TEST_PLAN.md#t04--revue-de-clôture-m03-c--9-décembre-2026) couvre l’API locale, le simulateur iOS et les tests automatisés. La recherche écarte les anciennes réponses dès la frappe, conserve le cadrage entre carte et liste et permet de recharger séparément le fond de carte. Les 40 tests Flutter et les 36 tests Laravel (243 assertions) passent en local.

M03 reste ouvert pour les essais physiques iOS et Android à Cotonou et la validation du porteur. Après acceptation, proposer M04-01 pour actualiser les fiches à l’ouverture, présenter la date connue et les médias validés et gérer le retrait d’une fiche.

## SC-04 · M04-A · 9 décembre 2026

Le feu vert du porteur ouvre M04. Les contrôles terrain de M03 restent consignés dans T04. La fiche relit les informations publiques à chaque ouverture depuis la liste ou la carte. Le [contrat des médias](MILESTONE_04_MEDIA_PROGRESS.md) et la [recette de consultation](TEST_PLAN.md#t05--consultation-m04-a--9-décembre-2026) décrivent le périmètre et les preuves. Les 45 tests Flutter et 38 tests Laravel (271 assertions) passent en local.

M04 reste actif. Sur accord du porteur, poursuivre avec M04-B pour contrôler la destination, gérer l’absence d’application de navigation et réaliser la recette de l’itinéraire sur iOS et Android.

## SC-04 · M04-B · 9 décembre 2026

La [recette d’itinéraire](TEST_PLAN.md#t05--itinéraire-m04-b--9-décembre-2026) couvre le choix de navigation, le secours par copie, le contrôle de destination et le retour à la fiche. Les 52 tests Flutter et 38 tests Laravel (271 assertions) passent en local. Le simulateur iOS a ouvert Plans. L’émulateur Android a confirmé la destination dans Google Maps.

La clôture terrain de M04 attend les essais physiques et l’acceptation du porteur. Prochaine étape proposée après accord, M05-01 pour confirmer l’entrée au dépôt d’une mosquée, vérifier la précision, gérer la reprise des permissions et prévenir les doublons proches.

## SC-05 · M05-A · 9 décembre 2026

Le feu vert du porteur ouvre le module de contribution. Les essais physiques T05 restent inscrits au plan de recette. M05-01 permet de corriger et confirmer l’entrée, de reprendre la localisation après les réglages et de consulter les fiches proches avant dépôt. Les [choix de proximité](MILESTONE_03_CONTRIBUTION_MODERATION.md#m05-a--confirmer-lentrée-avant-le-dépôt) sont provisoires. La [recette T06](TEST_PLAN.md#t06--position-de-lentrée-et-doublons-m05-a--9-décembre-2026) distingue mesure simulée et contrôles terrain. Les 59 tests Flutter et les 39 tests Laravel (277 assertions) passent en local.

M05 reste actif. Prochaine étape sur accord du porteur, M05-B pour terminer le parcours photo, les permissions, la reprise après interruption et la vérification de la réception privée côté Laravel.

## SC-05 · M05-B · 9 décembre 2026

La préparation de cinq photos, le choix de la couverture, la reprise limitée pendant la sélection et le dépôt privé sont implémentés. Les 64 tests Flutter et les 41 tests Laravel (313 assertions) passent en local. La [recette photo](TEST_PLAN.md#t06--photos-et-formulaire-m05-b--9-décembre-2026) détaille les preuves et les essais physiques restants.

M05 reste ouvert. Prochaine étape proposée sur accord du porteur, M05-C pour la visibilité du contributeur, le suivi personnel des propositions et la correction sans création de doublon.

## SC-05 · M05-C · 9 décembre 2026

Le suivi personnel et la correction sur le même identifiant sont implémentés. La migration des révisions est appliquée en local. Les 66 tests Flutter et 44 tests Laravel (361 assertions) passent. Voir le [contrat de correction](MILESTONE_03_CONTRIBUTION_MODERATION.md#m05-c--mes-contributions) et la [recette T07](TEST_PLAN.md#t07--suivi-et-corrections-m05-c--9-décembre-2026).

Étape suivante sur accord du porteur, M05-D pour la recette intégrée des contributions et les contrôles physiques. M05 reste ouvert.

## SC-05 · M05-D · 9 décembre 2026

[Recette intégrée T06 et T07](TEST_PLAN.md#t06-et-t07--recette-intégrée-m05-d--9-décembre-2026) réalisée sur iPhone 17 Pro Max simulé et Laravel isolé. Deux circuits de correction et publication, un refus motivé, une migration réversible et les courriels SMTP locaux ont été vérifiés. Le message de confirmation de correction reste cohérent après une publication rapide. Les notifications de contribution utilisent désormais deux versions françaises, HTML et texte brut. Les 66 tests Flutter et 45 tests Laravel (380 assertions) passent en local.

M05 reste en recette terrain. Clôture après vérification physique, réception externe autorisée, arbitrage des homonymes et acceptation du porteur. M06 reste en attente.

## SC-05 · M05-E · 9 décembre 2026

Le [contrôle des homonymes](MILESTONE_03_CONTRIBUTION_MODERATION.md#m05-e--distinguer-un-homonyme-dun-doublon) est disponible par API de modération. La migration locale conserve les trois fiches de démonstration. Les [essais T07](TEST_PLAN.md#t07--homonymes-et-doublons-m05-e--9-décembre-2026) incluent la concurrence PostgreSQL et la sélection mobile par adresse. Résultats locaux de 67 tests Flutter et de 49 tests Laravel (420 assertions) sur chacune des deux bases.

Le développement M05 est terminé. L’acceptation reste ouverte pour la recette terrain T06, la réception externe autorisée et la décision du porteur. Aucun démarrage de M06 sans accord.

## SC-06 · M06-A · 9 décembre 2026

Le feu vert du porteur ouvre M06. Les contrôles terrain de M05 restent inscrits au plan. Le [signalement authentifié](MILESTONE_03_CONTRIBUTION_MODERATION.md#m06-a--signalement-dune-fiche-ou-dune-photo) distingue fiche et photo. La [recette T08](TEST_PLAN.md#t08--signalements-m06-a--9-décembre-2026) confirme les deux dépôts. Résultats locaux de 70 tests Flutter et 53 tests Laravel (484 assertions) sur SQLite et PostgreSQL. La migration locale conserve les trois lieux de démonstration.

Prochaine étape sur accord du porteur, M06-B pour le suivi personnel, la décision et les notifications destinées à l’auteur. M06-C clôturera la recette intégrée.

## SC-06 · M06-B · 9 décembre 2026

Le suivi personnel et la notification de décision sont implémentés. La [recette T08](TEST_PLAN.md#t08--suivi-personnel-m06-b--9-décembre-2026) couvre le simulateur et la capture locale des courriels. Les 74 tests Flutter et les 57 tests Laravel (520 assertions sur chacun des moteurs SQLite et PostgreSQL) passent. La migration est appliquée au pilote local.

M06 reste ouvert. Sur accord du porteur, M06-C réunira le dépôt sur fiche et photo, la revue, la confidentialité, les notifications et les contrôles de non-régression dans une recette de bout en bout avant décision de clôture.

## SC-06 · M06-C · 9 décembre 2026

Recette technique locale validée pour M06-01. Le [plan T08](TEST_PLAN.md#t08--recette-intégrée-m06-c--9-décembre-2026) consigne les contrôles HTTP et les limites de la recette. Deux corrections sécurisent la résolution des identifiants et la confirmation mobile. Les 75 tests Flutter passent, ainsi que 59 tests Laravel et 579 assertions sur chacun des deux moteurs. Pint et l’analyse Dart passent.

L’acceptation finale reste soumise au porteur, avec réception externe et essai sur appareil physique à confirmer. Prochaine étape proposée sur accord, M07-A pour la connexion web des modérateurs, la protection CSRF, les restrictions par rôle et la déconnexion.

## SC-07 · M07-A · 9 décembre 2026

La [nouvelle présentation de Mes signalements](recette/m06/m6c-history.png) distingue le motif, les précisions et la réponse. Vérification sur iPhone 17 Pro Max simulé avec données de démonstration, puis retour au pilote local. Analyse Dart et 75 tests Flutter réussis.

M07-01 est livré localement. Le portail Blade réutilise les comptes Laravel sans nouvelle infrastructure. Les [contrôles T09](TEST_PLAN.md#t09--accès-web-m07-a--9-décembre-2026) couvrent la connexion et la révocation. Les deux moteurs passent chacun 65 tests Laravel et 632 assertions.

Sur accord du porteur, M07-B ajoutera les indicateurs de file et d’ancienneté à l’accueil. Les décisions restent prévues en M07-C et M07-D, puis la traçabilité en M07-E et la recette intégrée en M07-F.

## SC-07 · M07-B · 9 décembre 2026

Tableau de bord livré sur la route web protégée. Les 69 tests Laravel passent avec 661 assertions sur SQLite et PostgreSQL. Pint et les contrôles Chrome de la [recette T09](TEST_PLAN.md#t09--tableau-de-bord-m07-b--9-décembre-2026) passent. Aucun changement du client mobile ou du schéma.

Étape suivante sur accord, M07-C pour examiner les propositions dans une file paginée, consulter les preuves privées, contrôler les doublons et enregistrer une décision motivée avec gestion des conflits.

## SC-07 · M07-C · 9 décembre 2026

La file et les décisions sur les propositions sont disponibles sur le web. La [recette T09](TEST_PLAN.md#t09--propositions-m07-c--9-décembre-2026) couvre le conflit entre opérateurs et la reprise après correction. Les 76 tests Laravel passent avec 736 assertions sur SQLite et sur PostgreSQL. Composer et Pint passent.

Étape suivante soumise au porteur, M07-D pour examiner les signalements de fiches et de photos, séparer la note interne de la réponse et contrôler les retraits ciblés.

## SC-07 · M07-D · 9 décembre 2026

Le portail traite les signalements en attente et permet le retrait motivé de leur cible. La [recette T09](TEST_PLAN.md#t09--signalements-m07-d--9-décembre-2026) confirme les contrôles de concurrence et la relecture mobile. Les 82 tests Laravel et 810 assertions passent sur chacun des moteurs SQLite et PostgreSQL. La migration locale conserve les trois lieux du pilote. Aucun envoi externe pendant la recette.

Prochaine étape sur accord du porteur, M07-E pour journaliser les décisions et les retraits, préserver les événements successifs et fournir un historique filtrable aux opérateurs autorisés.

## SC-07 · M07-E · 9 décembre 2026

Le journal et les chronologies sont livrés localement. Les 89 tests Laravel et 859 assertions passent sur SQLite et PostgreSQL. La [recette T09](TEST_PLAN.md#t09--journal-m07-e--9-décembre-2026) documente la reprise et les protections. La migration locale a conservé les trois lieux et n’a trouvé aucune décision à reprendre.

M07 reste ouvert. Sur accord du porteur, M07-F réunira la recette des accès, du tableau de bord, des deux files, des retraits, du journal et de la synchronisation avec le mobile, puis le bilan de clôture.

## M07-F · Recette intégrée du 9 décembre 2026

La [recette T09](TEST_PLAN.md#t09--recette-intégrée-m07-f--9-décembre-2026) clôt le volet technique local de M07. Les files API sont bornées, les réponses des propositions excluent les données personnelles superflues et les chemins refusent les identifiants mal formés avant interrogation SQL. Aucun changement de schéma. La validation par le porteur sur appareil réel reste à confirmer.

Prochaine étape proposée sur accord du porteur, M08-A. Vérifier pour chaque événement les destinataires, le contenu, la confidentialité et le nombre d’avis remis. M08-B couvrira les pannes, la surveillance et la reprise sans doublon.

## M08-A · Communications du 9 décembre 2026

La [recette T10](TEST_PLAN.md#t10--notifications-m08-a--9-décembre-2026) valide localement les destinataires, le contenu et la suppression des doublons sur les quatre familles de notifications. Les messages partagent une présentation HTML et texte en français. Le rôle de modération et la validité du code sont contrôlés au départ du courriel.

M08 reste ouvert. Sur accord du porteur, M08-B couvrira les pannes SMTP, la visibilité des échecs et la reprise des travaux interrompus.

## M08-B · Fiabilité des communications · 10 décembre 2026

M08 est clôturé techniquement pour le pilote local. Les notifications disposent de reprises progressives, d’un suivi des échecs et d’un rapprochement manuel en cas de confirmation SMTP perdue. La [recette des pannes](TEST_PLAN.md#t10--pannes-et-reprise-m08-b--10-décembre-2026) complète les contrôles des destinataires et de confidentialité. Aucun envoi externe.

Prochaine étape proposée, M09-A. Délimiter les droits d’administration et de modération du portail, protéger les changements de rôle et en conserver la trace. L’administration des territoires suivra dans M09.

## M09-A · Gestion des accès · 10 décembre 2026

Le portail permet aux administrateurs d’attribuer et de retirer les trois rôles du pilote. La [recette T11](TEST_PLAN.md#t11--administration-des-accès-m09-a--10-décembre-2026) confirme les contrôles sur sessions existantes et la traçabilité. La migration ajoute l’historique des changements. L’activation du premier administrateur du pilote local a été enregistrée après sauvegarde de la base.

Prochaine étape proposée, M09-B. Configurer les territoires du pilote, affecter les modérateurs et vérifier le cloisonnement des files, des décisions, du journal et des alertes.

## M09-B · Territoires de modération · 10 décembre 2026

M09 est clôturé techniquement pour le pilote local. L’administrateur configure les territoires et affecte les modérateurs depuis le portail. Les décisions et les affectations sont contrôlées sous transaction. Les alertes ciblent l’équipe du territoire au dépôt puis vérifient l’affectation au traitement. La [recette T11](TEST_PLAN.md#t11--territoires-de-modération-m09-b--10-décembre-2026) couvre le transfert et le retrait sur des sessions ouvertes.

Sur accord du porteur, M10-A préparera la vérification des candidats de Cotonou sur le terrain. Les critères de précision, les preuves de localisation, les droits sur les photos et les conditions de publication seront consignés avant collecte.

## Ajout mondial et M10-A · 10 décembre 2026

Le parcours de première contribution dans une ville sans modérateur local est validé sur l’iPhone 17 Pro Max simulé avec le backend et le portail web locaux. Le mobile utilise l’entrée confirmée et sa localité pour les dépôts et corrections. L’accueil recherche automatiquement les mosquées proches lorsque le mode et la permission le permettent.

Après cette recette, M10-A a produit le [carnet terrain des 16 candidats de Cotonou](recette/m10/CARNET_TERRAIN_COTONOU.md). Les critères proposés de précision, de couverture et de suivi des coûts y sont consignés. La vérification physique et les décisions de publication constituent la phase suivante, M10-B.

## M10-B · Recette et décision du 10 décembre 2026

L’import du registre vérifie les justificatifs requis avant écriture et conserve la date du constat. Le seeder de démonstration est réservé au développement et aux tests. La notice publique est accessible depuis le mobile. La restauration SQLite et le contrôle des originaux privés ont été exercés en isolation.

**Décision de recette : ouverture publique différée.** M10 reste ouvert pour les visites, les droits et décisions des fiches retenues, les mesures de coût, la validation de la notice et la reprise sur l’hébergement cible. Le [dossier de décision](recette/m10/DECISION_PILOTE.md) précise les preuves attendues et la prochaine revue.

## Complément du MVP · Prier sur place

Les fiches, la recherche mobile et le portail de modération prennent en charge la Joumou’a, l’espace de prière pour les femmes et les ablutions. La [recette fonctionnelle](recette/PRIER_SUR_PLACE.md) décrit les décisions de publication et le contrôle à réaliser lors des visites M10-B.
