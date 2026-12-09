# Feuille de route de développement

## Objet du document

Cette feuille de route décrit l'ordre de réalisation de SajdaWay. Elle vise à éviter de commencer par des fonctionnalités secondaires et à garantir que chaque étape produise une base testable et utile.

Le projet sera développé par incréments. Une phase ne sera considérée comme terminée que lorsque ses fonctionnalités auront été testées, documentées et vérifiées sur les appareils ciblés.

## Phase 0 - Cadrage opérationnel

### Objectif

Transformer la vision produit en décisions suffisamment précises pour commencer le développement sans ambiguïté.

### Travaux

- confirmer le nom SajdaWay et son identité visuelle ;
- choisir la première ville ou zone pilote ;
- définir les informations visibles sur une fiche de mosquée ;
- préciser les règles de publication, correction et archivage ;
- définir les niveaux de visibilité du contributeur ;
- rédiger la politique de confidentialité et les conditions d'utilisation ;
- comparer les fournisseurs de cartes, de géocodage et de stockage ;
- préparer les critères d'acceptation du MVP.

### Livrable

Un périmètre MVP validé, une liste de décisions documentées et des parcours utilisateurs approuvés.

## Phase 1 - Fondations du projet

### Objectif

Créer un socle de développement reproductible et contrôlé.

### Travaux

- stabiliser les projets Flutter et Laravel ;
- définir les environnements local, test et préproduction ;
- configurer les variables d'environnement sans exposer de secrets ;
- mettre en place le formatage, l'analyse statique et les tests automatisés ;
- configurer l'intégration continue ;
- définir les conventions de branches, commits et revues ;
- préparer les logs, la gestion des erreurs et les contrôles de santé.

### Critères de sortie

Un nouveau développeur doit pouvoir installer le projet, lancer les tests et démarrer les deux applications en suivant uniquement la documentation.

## Phase 2 - Recherche et consultation

### Objectif

Permettre à un utilisateur de trouver une mosquée et de comprendre immédiatement les informations disponibles.

### Travaux

- écran d'accueil clair ;
- demande contextualisée de la localisation ;
- carte centrée sur la position de l'utilisateur ;
- recherche autour de soi et par zone ;
- liste et carte des résultats ;
- fiche détaillée d'une mosquée ;
- distance approximative et date de vérification ;
- ouverture d'un itinéraire externe ;
- états de chargement, d'erreur et d'absence de résultat ;
- adaptation aux petits écrans et aux connexions lentes.

### Tests

- permission accordée, refusée ou révoquée ;
- recherche sans résultat ;
- résultats nombreux ;
- adresse ou coordonnées incomplètes ;
- texte long et écran de petite taille ;
- perte temporaire de réseau.

## Phase 3 - Ajout d'une mosquée

### Objectif

Permettre à la communauté d'enrichir la base de manière simple et contrôlée.

### Travaux

- parcours d'ajout ;
- capture de la position avec consentement ;
- confirmation et déplacement du marqueur ;
- formulaire d'informations ;
- ajout facultatif de photos ;
- choix de visibilité du contributeur ;
- confirmation avant envoi ;
- affichage du statut de la contribution ;
- prévention des doublons proches.

### Critères de qualité

Aucune position personnelle ni historique de déplacement ne doit être publié. Toute contribution doit être identifiable dans le système pour la modération, même si son auteur choisit l'anonymat public.

## Phase 4 - Corrections et modération

### Objectif

Maintenir la fiabilité de la base et limiter les abus.

### Travaux

- signalement d'une fiche ;
- catégories de signalement ;
- proposition de correction ;
- file de traitement pour les modérateurs ;
- publication, demande de correction, rejet et archivage ;
- historique des décisions ;
- gestion des photos signalées ;
- détection et regroupement des doublons ;
- limitation des contributions abusives ;
- possibilité de revendiquer une fiche par un responsable.

### Critères de sortie

Un signalement doit pouvoir être suivi de sa création jusqu'à sa résolution. Une fiche fermée ou incorrecte doit pouvoir être corrigée sans perdre l'historique nécessaire à l'audit.

## Phase 5 - Pilote terrain

### Objectif

Vérifier l'utilité réelle de l'application dans une zone limitée.

### Travaux

- importer ou saisir un premier jeu de données vérifié ;
- recruter un petit groupe de testeurs ;
- tester les parcours dans des conditions réelles ;
- mesurer la qualité des positions ;
- observer les erreurs d'utilisation ;
- mesurer les délais de traitement des signalements ;
- corriger les problèmes prioritaires ;
- décider si le MVP est prêt à être élargi.

### Décision de sortie

L'élargissement ne sera décidé qu'après analyse des retours, de la fiabilité des données, des coûts et de la capacité de modération.

## Phase 6 - Préparation de la première publication

### Travaux

- finaliser la politique de confidentialité ;
- vérifier les permissions mobiles ;
- préparer les fiches de store ;
- sécuriser les clés et services externes ;
- configurer la sauvegarde et la supervision ;
- effectuer les tests de régression ;
- vérifier les performances et la consommation réseau ;
- préparer une procédure de support et de correction urgente.

## Phase 7 - Extension progressive

Après validation du pilote :

- ajouter des villes puis des pays ;
- introduire de nouvelles langues ;
- améliorer l'import et la vérification des données ;
- étudier les horaires de prière ;
- ajouter les notifications si le besoin est confirmé ;
- proposer un mode hors ligne ciblé ;
- développer les outils destinés aux responsables de mosquées.

## Règle de priorisation

Une fonctionnalité est prioritaire si elle améliore directement la capacité à trouver une mosquée, la fiabilité de la fiche, la sécurité, la confidentialité ou la modération. Les fonctions de communication, d'avis, d'annonces et de réseau social restent secondaires tant que le socle n'est pas fiable.

