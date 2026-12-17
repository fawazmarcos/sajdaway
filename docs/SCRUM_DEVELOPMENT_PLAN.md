# Plan de pilotage Scrum - SajdaWay

## 1. Mode de pilotage

Le projet SajdaWay sera développé par incréments courts et vérifiables. Chaque étape devra produire un résultat utilisable, testé et documenté avant le passage à l'étape suivante.

Le développement sera organisé autour de modules fonctionnels. Un module ne sera pas considéré comme terminé uniquement parce que son interface existe : il devra également intégrer ses règles métier, sa sécurité, ses états d'erreur, ses tests et sa documentation minimale.

Le cycle de travail retenu est le suivant :

1. préparation de l'étape ;
2. clarification des objectifs et critères d'acceptation ;
3. implémentation ;
4. tests et contrôle qualité ;
5. revue de résultat ;
6. correction des écarts ;
7. validation de fin d'étape ;
8. annonce de l'étape suivante.

Aucune nouvelle étape importante ne sera commencée tant que la précédente n'est pas explicitement clôturée.

## 2. Rôles

### Pilotage technique

Le pilotage technique assure le découpage, l'ordre des dépendances, les choix d'architecture, la qualité du code, la sécurité, les tests et la documentation.

### Validation produit

La validation produit revient au porteur du projet. Il valide les décisions importantes, les comportements attendus et le passage à l'étape suivante.

### Revue de sprint

À la fin de chaque étape, un bilan sera présenté avec :

- ce qui a été réalisé ;
- ce qui a été vérifié ;
- les éventuelles limites ;
- les décisions qui restent ouvertes ;
- l'étape suivante proposée.

## 3. Règles de fonctionnement

- Une seule étape principale sera active à la fois.
- Les fonctionnalités seront développées dans l'ordre de leurs dépendances.
- Aucun code provisoire ne sera présenté comme une fonctionnalité terminée.
- Toute décision importante sera inscrite dans la documentation.
- Tout module devra prévoir ses cas nominaux, ses erreurs et ses états vides.
- Les tests seront écrits avec la fonctionnalité, et non après plusieurs étapes.
- Les secrets, clés de service et données personnelles ne seront jamais commités.
- Une amélioration hors périmètre sera ajoutée au backlog au lieu d'interrompre l'étape en cours.
- Les changements importants seront regroupés dans des commits lisibles et cohérents.

## 4. Définition d'une étape terminée

Une étape est terminée lorsque :

- son périmètre est implémenté ;
- les critères d'acceptation sont vérifiés ;
- les tests pertinents passent ;
- les erreurs principales sont gérées ;
- les règles de sécurité sont vérifiées ;
- l'interface possède ses états de chargement, vide, succès et erreur lorsque nécessaire ;
- la documentation concernée est mise à jour ;
- le dépôt est propre et le commit est poussé ;
- le bilan est présenté pour validation.

## 5. Modules du produit

### Module A - Fondations et qualité

Ce module fournit le cadre de travail commun : environnements, conventions, configuration, tests, analyse statique, gestion des erreurs, documentation et intégration continue.

Il ne doit pas contenir de logique métier prématurée.

### Module B - Identité et accès

Ce module couvrira les comptes utilisateurs, la connexion mobile, la déconnexion, la révocation des sessions et les préférences de visibilité du contributeur.

La consultation publique devra rester aussi simple que possible. Les actions de contribution ou de modération pourront nécessiter un compte selon la décision produit retenue.

### Module C - Carte et recherche

Ce module constitue le cœur de la première version. Il permettra de consulter une carte, rechercher une zone, afficher les mosquées proches et gérer les états liés à la localisation et au réseau.

### Module D - Fiche mosquée

Ce module présentera les informations publiques d'une mosquée : nom, position, adresse, photos validées, informations pratiques, distance, date de vérification et accès à l'itinéraire.

### Module E - Contribution et ajout

Ce module permettra d'ajouter une mosquée, de confirmer ou déplacer son emplacement, de renseigner les informations disponibles et de choisir la visibilité de son identité.

### Module F - Corrections et signalements

Ce module permettra aux utilisateurs de signaler une erreur, un doublon, une fermeture, une mauvaise position ou un contenu inapproprié.

### Module G - Modération

Ce module donnera aux modérateurs les moyens de traiter les contributions, corrections, photos et signalements, avec un historique des décisions.

### Module H - Revendication par les responsables

Ce module permettra à un responsable de mosquée de demander la gestion de sa fiche selon une procédure de vérification à définir.

### Module I - Photos et médias

Ce module gérera les limites, contrôles, validations, suppressions et signalements liés aux photos.

### Module J - Pilote et qualité des données

Ce module ne correspond pas uniquement à du code. Il regroupera la préparation des données initiales, les tests terrain, les indicateurs de qualité, les retours utilisateurs et la décision d'élargissement.

### Module K - Internationalisation et évolution

Ce module couvrira les langues, les formats locaux et les évolutions validées après le pilote : horaires de prière, notifications, mode hors ligne ciblé et outils avancés.

Le développement des horaires de prière et du Chourouk suit la [feuille de route en quatre phases](FEUILLE_DE_ROUTE_HORAIRES_DE_PRIERE.md).

## 6. Ordre des jalons fonctionnels

Les étapes techniques internes sont regroupées en jalons plus larges. Le porteur du projet ne sera sollicité qu'à la fin d'un jalon produisant une valeur visible, une décision structurante ou un résultat exploitable.

Un jalon peut contenir plusieurs tâches et plusieurs sous-étapes. Elles seront pilotées en interne et ne feront pas l'objet d'une demande de validation séparée lorsqu'elles restent dans le périmètre déjà approuvé.

### Jalon 1 - Socle fiable du projet

Ce jalon regroupe le cadrage initial, la consolidation des environnements, les contrôles de qualité, la CI, la configuration email et les règles de travail.

Résultat attendu : un projet installable, contrôlé automatiquement et prêt à recevoir le premier module métier.

Statut : terminé.

### Jalon 2 - Première expérience visible de recherche

Ce jalon regroupera la définition du contrat fonctionnel, les données de référence, la base de mosquées de démonstration à Cotonou, l'API de consultation, la recherche, la carte, la liste de résultats et la fiche d'une mosquée.

Résultat attendu : un utilisateur peut ouvrir SajdaWay, consulter les mosquées de Cotonou, rechercher une zone et ouvrir une fiche compréhensible.

### Jalon 3 - Contribution contrôlée et modération

Ce jalon regroupera l'ajout géolocalisé d'une mosquée, la confirmation du marqueur, la visibilité du contributeur, les doublons, les signalements, la file de modération et les notifications email associées.

Résultat attendu : un utilisateur peut proposer une mosquée, mais celle-ci reste invisible au public jusqu'à une décision de modération ; les personnes concernées reçoivent les notifications prévues.

### Jalon 4 - Pilote réel à Cotonou

Ce jalon regroupera les photos, la préparation des données réelles, les tests sur appareils, les tests terrain, les retours utilisateurs, les indicateurs de qualité et les corrections nécessaires au pilote.

Résultat attendu : SajdaWay fonctionne dans une zone limitée avec un processus réel de contribution et de modération.

### Jalon 5 - Préparation de l'expansion

Ce jalon regroupera l'internationalisation, les outils des responsables de mosquées, les améliorations de qualité des données et les fonctions avancées validées par le pilote.

Résultat attendu : le produit peut être étendu à d'autres villes sans dégrader la qualité ni la capacité de modération.

## 7. Sous-étapes pilotées en interne

Les éléments suivants restent nécessaires, mais ils seront traités à l'intérieur des jalons et ne déclencheront pas de demande de validation séparée :

### Étape 0 - Validation du cadre de travail

Objectif : valider le nom, le périmètre initial, la zone pilote, les décisions de confidentialité et le mode de collaboration.

Décisions désormais confirmées : Cotonou, Bénin est la zone pilote ; les contributions sont publiées uniquement après modération ; les notifications email font partie du socle initial.

Livrables :

- périmètre MVP confirmé ;
- zone pilote choisie ;
- règles de visibilité du contributeur confirmées ;
- critères d'acceptation initiaux validés ;
- backlog initial accepté.

### Étape 1 - Socle de qualité

Objectif : rendre le projet réellement prêt à évoluer.

Travaux :

- vérifier la structure Flutter et Laravel ;
- définir les environnements local, test et préproduction ;
- vérifier les fichiers de configuration ;
- ajouter les conventions de qualité ;
- préparer les tests et l'intégration continue ;
- contrôler les logs et la gestion des erreurs ;
- documenter l'installation complète.

### Étape 2 - Contrat fonctionnel et données de référence

Objectif : définir précisément ce qu'est une mosquée dans l'application et ce que chaque écran doit afficher.

Travaux :

- finaliser les champs obligatoires et facultatifs ;
- définir les statuts d'une fiche ;
- définir les règles de doublon ;
- définir les catégories de signalement ;
- définir les états de publication ;
- préparer les données de démonstration ;
- valider les parcours et les critères d'acceptation.

### Étape 3 - Recherche sans contribution

Objectif : permettre de consulter une première base de mosquées.

Travaux :

- recherche par zone ;
- carte ;
- liste de résultats ;
- fiche mosquée ;
- distance ;
- états de chargement, vide et erreur ;
- itinéraire externe.

Cette étape doit être utilisable avant de développer l'ajout communautaire.

### Étape 4 - Géolocalisation et ajout

Objectif : permettre à un utilisateur autorisé d'ajouter une mosquée correctement positionnée.

Travaux :

- permission de localisation ;
- capture de position ;
- confirmation et déplacement du marqueur ;
- formulaire ;
- visibilité du contributeur ;
- prévention des doublons ;
- statut de contribution.

### Étape 5 - Corrections et signalements

Objectif : permettre à la communauté de participer à la qualité de la base.

Travaux :

- correction d'une fiche ;
- signalement ;
- catégories de motifs ;
- suivi de l'état d'un signalement ;
- protection contre les abus ;
- tests des cas limites.

### Étape 6 - Modération

Objectif : donner à l'équipe les outils nécessaires pour contrôler les données.

Travaux :

- file des contributions ;
- file des signalements ;
- actions de publication, correction, rejet et archivage ;
- historique ;
- gestion des utilisateurs abusifs ;
- contrôles de permissions.

### Étape 7 - Photos et revendication

Objectif : enrichir les fiches tout en protégeant la qualité et les droits.

Travaux :

- ajout et contrôle de photos ;
- suppression et signalement ;
- revendication d'une fiche ;
- procédure de vérification ;
- distinction entre fiche communautaire et fiche revendiquée.

### Étape 8 - Pilote terrain

Objectif : valider le produit dans une zone limitée.

Travaux :

- préparer les données réelles ;
- tester sur plusieurs appareils ;
- mesurer la précision des positions ;
- recueillir les retours ;
- traiter les signalements réels ;
- analyser les coûts ;
- décider du passage à l'expansion.

### Étape 9 - Expansion contrôlée

Objectif : étendre le service sans dégrader la qualité.

Travaux :

- nouvelles villes ;
- nouvelles langues ;
- amélioration de la modération ;
- indicateurs de qualité ;
- évolutions priorisées par les retours du pilote.

## 8. Backlog initial priorisé

### Priorité P0 - Indispensable

- cadrage validé ;
- installation reproductible ;
- API et application testables ;
- recherche par zone ;
- carte ;
- fiche mosquée ;
- géolocalisation ;
- ajout avec confirmation de position ;
- signalement ;
- modération minimale ;
- protection des données personnelles ;
- tests des parcours principaux.

### Priorité P1 - Important après le cœur du MVP

- revendication par un responsable ;
- photos ;
- détection et fusion de doublons ;
- historique détaillé ;
- indicateurs de qualité ;
- internationalisation initiale ;
- mode hors ligne ciblé.

### Priorité P2 - À étudier après le pilote

- horaires de prière ;
- notifications ;
- annonces ;
- événements ;
- avis ;
- tableau de bord avancé ;
- dons ;
- fonctions communautaires supplémentaires.

## 9. Prochain jalon proposé

Le prochain jalon à démarrer est :

**Jalon 2 - Première expérience visible de recherche**

Ce jalon regroupera plusieurs sous-étapes et ne fera l'objet que d'un bilan global. Il devra notamment :

- définir les informations minimales d'une fiche ;
- préparer les données de démonstration de Cotonou ;
- exposer la consultation via l'API ;
- afficher la carte et les résultats dans Flutter ;
- présenter une fiche de mosquée exploitable ;
- gérer les états de chargement, vide, erreur et nouvelle tentative ;
- vérifier le parcours sur mobile.

Le bilan ne sera présenté qu'une fois cette première expérience visible et testable.

## 10. Rituels de suivi

À chaque étape :

- un objectif unique est défini ;
- les tâches sont découpées ;
- les critères de sortie sont annoncés ;
- le code est testé au fur et à mesure ;
- un bilan est présenté ;
- l'étape suivante est proposée et attend la validation.

Le projet avancera donc de manière maîtrisée, sans multiplier les fonctionnalités incomplètes et sans interrompre inutilement le développement pour des validations intermédiaires sans valeur utilisateur.

