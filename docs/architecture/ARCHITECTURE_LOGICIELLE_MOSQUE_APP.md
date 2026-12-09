# Mosque App

## Document de cadrage produit

**Version :** 0.2  
**Statut :** Document de cadrage initial  
**Date :** 9 décembre 2026

---

## 1. Introduction

Mosque App est un projet d'application mobile destiné à faciliter la recherche de mosquées et de salles de prière, partout où l'utilisateur se trouve.

L'idée est née d'une situation simple et fréquente : lorsqu'une personne se déplace dans une ville qu'elle connaît peu, elle peut avoir du mal à identifier un lieu de prière. Certaines mosquées sont très visibles, tandis que d'autres se trouvent dans une rue secondaire, un quartier résidentiel ou un emplacement peu signalé. Il arrive alors qu'une mosquée existe à proximité sans que le voyageur puisse facilement la trouver.

Mosque App a pour ambition de répondre à ce besoin de manière simple, fiable et utile. L'utilisateur pourra consulter une carte, rechercher les mosquées situées dans une zone donnée, découvrir leurs informations principales et obtenir un itinéraire pour s'y rendre.

L'application aura une vocation internationale. Elle devra pouvoir être utilisée dans différents pays, par des personnes ayant des langues, des habitudes et des niveaux de familiarité avec les outils numériques différents. Cette ambition mondiale devra toutefois être atteinte progressivement, en commençant par une zone pilote afin de garantir la qualité du service.

## 2. Vision du projet

La vision de Mosque App est de devenir un outil de référence pour trouver un lieu de prière, aussi bien dans son quartier que lors d'un déplacement dans une autre ville ou un autre pays.

L'application ne doit pas être conçue comme un simple annuaire statique. Sa valeur reposera sur une base d'informations vivante, enrichie par les utilisateurs et maintenue avec sérieux. Une personne pourra ajouter une mosquée qu'elle vient de découvrir, corriger une information devenue obsolète ou signaler qu'une fiche n'est plus exacte.

Cette dimension collaborative est essentielle, mais elle implique également une responsabilité importante : une information publiée dans l'application doit être suffisamment fiable pour qu'un utilisateur puisse s'y fier lorsqu'il cherche un lieu de prière.

Le projet devra donc trouver un équilibre entre deux exigences :

- permettre à la communauté d'enrichir rapidement la base ;
- maintenir un niveau de qualité et de confiance suffisant.

## 3. Problème auquel le projet répond

Aujourd'hui, la recherche d'une mosquée peut être compliquée pour plusieurs raisons. Les informations disponibles sur Internet sont parfois incomplètes, dispersées ou anciennes. Une mosquée peut ne pas apparaître correctement sur une carte, être enregistrée sous un nom différent, avoir déménagé ou ne pas disposer d'informations pratiques à jour.

Les personnes les plus concernées sont notamment :

- les voyageurs et les personnes en déplacement ;
- les étudiants ou travailleurs nouvellement installés dans une ville ;
- les personnes qui ne connaissent pas encore leur quartier ;
- les familles qui cherchent un lieu de prière adapté ;
- les membres de la communauté qui souhaitent faire connaître une mosquée locale ;
- les responsables de mosquées qui veulent maintenir leurs informations à jour.

Mosque App doit rendre cette recherche plus directe. L'utilisateur ne devrait pas avoir besoin de consulter plusieurs sources ou de parcourir longuement une carte pour savoir s'il existe une mosquée près de lui.

## 4. Objectifs du projet

Le premier objectif est de permettre à un utilisateur de trouver rapidement une mosquée proche de sa position ou d'une zone qu'il souhaite visiter.

Le deuxième objectif est de constituer progressivement une base de données utile et fiable, comprenant les mosquées connues mais aussi les petits lieux de prière moins visibles.

Le troisième objectif est de donner à la communauté un moyen simple de contribuer. Lorsqu'un utilisateur découvre une mosquée qui n'est pas encore référencée, il doit pouvoir proposer son ajout sans parcours complexe.

Le quatrième objectif est de protéger les utilisateurs et les contributeurs. L'application devra être transparente sur les données collectées, limiter la collecte de localisation au strict nécessaire et permettre à chacun de choisir si son identité est visible lorsqu'il contribue.

Enfin, le projet doit être conçu pour pouvoir évoluer progressivement vers plusieurs pays, plusieurs langues et différents usages, sans sacrifier la simplicité de l'expérience initiale.

## 5. Publics concernés

### Les personnes qui recherchent une mosquée

Elles utilisent principalement l'application pour voir les mosquées proches, consulter leurs informations et obtenir un itinéraire. Elles peuvent utiliser l'application sans contribuer à la base.

Leur besoin principal est la rapidité. Elles doivent comprendre immédiatement où elles se trouvent, quelles mosquées sont disponibles autour d'elles et quelle distance les sépare de chaque lieu.

### Les contributeurs

Ce sont les utilisateurs qui ajoutent une mosquée, proposent une correction ou signalent une erreur. Ils peuvent être des fidèles, des habitants du quartier, des voyageurs ou toute personne ayant une information utile.

L'application devra rendre leur contribution simple tout en expliquant clairement ce qui sera publié et ce qui restera privé.

### Les responsables de mosquées

Un responsable pourra, si le projet le prévoit, revendiquer la fiche de sa mosquée afin de confirmer ou de mettre à jour les informations publiques.

Cette revendication devra être encadrée. Elle ne devra pas donner automatiquement un pouvoir illimité sur la plateforme, ni empêcher la communauté de signaler une information incorrecte.

### Les modérateurs

Les modérateurs auront pour rôle de contrôler les ajouts, les corrections, les photos et les signalements. Leur objectif sera de maintenir la qualité de la base et de traiter les abus.

## 6. Expérience utilisateur attendue

L'expérience doit être simple, rapide et compréhensible dès la première ouverture.

Lorsqu'il souhaite trouver une mosquée, l'utilisateur doit pouvoir autoriser l'accès à sa position, voir les lieux proches sur une carte et ouvrir une fiche détaillée. Il doit également pouvoir rechercher une autre ville ou déplacer la carte vers une zone différente, sans être limité à sa position actuelle.

Chaque fiche devra présenter les informations essentielles de manière claire : nom, emplacement, adresse lorsqu'elle est disponible, photos, distance approximative, indications pratiques et date de dernière vérification. L'utilisateur pourra ensuite ouvrir un itinéraire dans son application de navigation habituelle.

Lorsqu'un utilisateur ajoute une mosquée, l'application devra récupérer sa position avec son accord, puis lui demander de vérifier le point affiché sur la carte. Cette étape est importante, car la position GPS peut être imprécise, notamment à l'intérieur d'un bâtiment ou dans une zone urbaine dense.

L'utilisateur devra pouvoir déplacer le marqueur avant de confirmer l'ajout. Il pourra ensuite renseigner le nom de la mosquée, ajouter les informations qu'il connaît et joindre une ou plusieurs photos.

## 7. Gestion de l'identité du contributeur

L'application devra respecter le choix de la personne qui ajoute une mosquée.

Plusieurs niveaux de visibilité pourront être proposés :

- contribution anonyme ;
- affichage d'un pseudonyme ;
- affichage du prénom ou du profil public.

La visibilité du contributeur devra être indépendante de la localisation de la mosquée. Le fait qu'une personne ajoute une mosquée ne doit jamais révéler son historique de déplacements, sa position habituelle ou les lieux qu'elle a consultés.

Par défaut, il est préférable de limiter les informations personnelles visibles publiquement. L'utilisateur doit comprendre clairement ce qui sera affiché avant de valider sa contribution.

## 8. Qualité et fiabilité des informations

La qualité des informations sera l'un des enjeux majeurs du projet. Une carte contenant des fiches inexactes peut faire perdre du temps à l'utilisateur et réduire rapidement sa confiance dans l'application.

Chaque fiche devra pouvoir être vérifiée, corrigée ou signalée. L'application pourra notamment afficher la date de dernière vérification et indiquer si les informations proviennent d'une contribution communautaire, d'un responsable de mosquée ou d'une vérification de la plateforme.

Il faudra prévoir des situations comme :

- une mosquée nouvellement créée ;
- une mosquée déplacée ;
- une mosquée temporairement fermée ;
- une mosquée définitivement fermée ;
- plusieurs fiches correspondant au même lieu ;
- une fiche dont les informations sont incomplètes ;
- une adresse ou une position incorrecte ;
- une photo ancienne ou sans rapport avec le lieu.

Une fiche ne devrait pas être supprimée sans raison ni historique. Lorsqu'une mosquée n'existe plus ou n'est plus accessible, elle pourra être marquée comme fermée ou archivée, afin de conserver une trace utile à la qualité de la base.

## 9. Modération et lutte contre les abus

La contribution communautaire doit être accompagnée d'un dispositif de modération dès le début du projet. La modération ne doit pas être considérée comme une fonction secondaire à ajouter plus tard.

Les utilisateurs devront pouvoir signaler :

- une mosquée inexistante ;
- une mosquée fermée ;
- une mauvaise localisation ;
- un doublon ;
- une information trompeuse ;
- une photo inappropriée ;
- un contenu publicitaire ou sans rapport avec le lieu ;
- une tentative d'usurpation de l'identité d'un responsable.

Les signalements devront être examinés selon des règles claires. Les décisions importantes devront être conservées afin de comprendre pourquoi une fiche a été publiée, corrigée, masquée ou archivée.

Le système devra également limiter les abus répétitifs. Il pourra notamment prendre en compte l'ancienneté du compte, le nombre de contributions précédentes, les signalements confirmés et le comportement général du contributeur.

Ces mécanismes devront rester proportionnés. L'objectif n'est pas de rendre l'ajout difficile, mais de protéger la qualité de la plateforme contre les fausses informations, le spam et les contenus inappropriés.

## 10. Contraintes de confidentialité

La localisation est une donnée sensible. Mosque App devra demander l'autorisation d'utiliser la position uniquement lorsqu'elle est nécessaire à une action précise, par exemple rechercher les mosquées proches ou positionner une nouvelle mosquée.

L'application ne devra pas conserver par défaut l'historique des déplacements de l'utilisateur. La position personnelle utilisée pour une recherche ne devra pas être publiée et ne devra pas être confondue avec la position publique de la mosquée ajoutée.

Les informations collectées devront être limitées à ce qui est utile au fonctionnement du service. La politique de confidentialité devra expliquer, dans un langage accessible, les données utilisées, leur finalité, leur durée de conservation et les droits de l'utilisateur.

Le projet devra également prévoir la possibilité de supprimer un compte et les données personnelles qui peuvent lui être associées, sous réserve des éléments nécessaires à la sécurité, à la modération ou aux obligations légales.

## 11. Photos et contenus publiés

Les photos peuvent rendre les fiches plus utiles, mais elles créent également des responsabilités.

L'application devra préciser que les contributeurs doivent publier uniquement des photos qu'ils ont le droit de partager. Les images devront être contrôlées avant ou après publication selon le niveau de risque retenu.

Il faudra notamment prévoir :

- une limite de taille et de format ;
- la suppression des informations techniques inutiles contenues dans les photos ;
- un mécanisme de signalement ;
- la possibilité de retirer une image problématique ;
- des règles concernant les personnes visibles sur les photos ;
- une attention particulière aux contenus publicitaires ou trompeurs.

## 12. Périmètre de la première version

La première version devra rester volontairement concentrée sur le besoin principal.

Elle devra permettre de :

- consulter les mosquées sur une carte ;
- rechercher une mosquée autour de soi ou dans une autre zone ;
- consulter une fiche claire ;
- obtenir un itinéraire ;
- ajouter une mosquée grâce à la géolocalisation ;
- confirmer ou corriger sa position sur la carte ;
- ajouter des informations et des photos ;
- choisir la visibilité de son identité ;
- signaler une erreur ou un abus ;
- suivre un premier processus de modération.

Les fonctionnalités comme les notifications de prière, les annonces, les événements, les avis publics, les dons ou le mode hors ligne complet pourront être étudiées ensuite. Elles ne doivent pas retarder la validation du besoin principal.

## 13. Contraintes de lancement

Même si l'application est pensée pour tous les pays, un lancement mondial immédiat présenterait un risque important. Les règles, les langues, la couverture cartographique et la qualité des données peuvent varier fortement d'un pays à l'autre.

Il est préférable de commencer par une ville ou une zone clairement définie. Cette phase permettra de vérifier :

- si les utilisateurs comprennent facilement l'application ;
- si l'ajout d'une mosquée est suffisamment simple ;
- si les informations sont fiables ;
- si les signalements sont correctement traités ;
- si la carte couvre correctement la zone ;
- si les responsables de mosquées souhaitent participer ;
- si les coûts de fonctionnement restent maîtrisés.

Après cette phase pilote, le projet pourra être étendu progressivement à d'autres villes puis à d'autres pays.

## 14. Principaux risques

Le premier risque est l'obsolescence des informations. Une fiche non mise à jour peut nuire directement à l'expérience de l'utilisateur. La date de vérification, les signalements et l'archivage devront donc être prévus dès le départ.

Le deuxième risque est la présence de doublons. Plusieurs utilisateurs peuvent ajouter le même lieu avec des noms légèrement différents. Le projet devra prévoir une procédure de détection et de regroupement.

Le troisième risque concerne les abus et les fausses contributions. Une personne pourrait ajouter un lieu inexistant, publier une photo inappropriée ou modifier volontairement une information. La modération et l'historique des actions devront réduire ce risque.

Le quatrième risque concerne la confidentialité. Une utilisation trop large de la géolocalisation pourrait inquiéter les utilisateurs. La collecte devra rester limitée, expliquée et contrôlable.

Le cinquième risque est la dispersion du projet. Ajouter trop tôt des annonces, des avis, des horaires, des événements ou des fonctions sociales pourrait rendre l'application difficile à utiliser et détourner l'équipe de son objectif principal.

## 15. Feuille de route proposée

### Étape 1 - Clarification du produit

Cette étape consiste à confirmer le nom, la cible de lancement, les informations qui doivent apparaître sur une fiche et les règles de visibilité du contributeur.

Il faudra également définir les règles de modération, les catégories de signalement, la politique de confidentialité et les conditions d'utilisation.

### Étape 2 - Conception de l'expérience

Les principaux écrans devront être conçus et testés : accueil, carte, recherche, fiche d'une mosquée, ajout d'une mosquée, confirmation de la position et signalement.

L'objectif sera de vérifier que l'application est compréhensible sans explication orale et qu'elle reste utilisable sur de petits écrans.

### Étape 3 - Première version fonctionnelle

La première version devra couvrir la consultation de la carte, la recherche, les fiches, l'itinéraire, l'ajout géolocalisé et le signalement.

Cette version pourra être testée avec un groupe limité d'utilisateurs dans une zone pilote.

### Étape 4 - Modération et amélioration

Les retours du pilote permettront d'améliorer les règles de publication, les contrôles, les doublons, les photos et le traitement des signalements.

Cette étape devra également permettre de mieux comprendre la participation des responsables de mosquées.

### Étape 5 - Extension progressive

Une fois le fonctionnement validé dans la zone pilote, l'application pourra être étendue à d'autres villes et pays. L'internationalisation, les langues supplémentaires, les notifications et certaines fonctions avancées pourront alors être priorisées selon les besoins réellement observés.

## 16. Décisions à prendre avant le développement

Les décisions suivantes devront être confirmées avant de commencer l'implémentation :

- la première ville ou le premier pays de lancement ;
- le nom définitif et l'identité visuelle ;
- les informations obligatoires d'une fiche ;
- la nécessité ou non de créer un compte pour ajouter une mosquée ;
- la publication immédiate ou différée des nouvelles fiches ;
- le niveau de visibilité proposé pour les contributeurs ;
- le processus de revendication d'une fiche par un responsable ;
- les rôles et responsabilités des modérateurs ;
- la politique de conservation des photos et des données ;
- la langue de lancement et les langues prévues ensuite.

## 17. Conclusion

Mosque App répond à un besoin concret, simple à comprendre et potentiellement utile à une large communauté. La force du projet ne reposera pas uniquement sur la carte ou la géolocalisation, mais surtout sur la confiance que les utilisateurs pourront accorder aux informations affichées.

Pour cette raison, la qualité des données, la modération, la confidentialité et la simplicité de l'expérience doivent être considérées comme des éléments centraux du produit.

La meilleure approche consiste à commencer modestement, dans une zone pilote, avec un périmètre clair. L'équipe pourra ainsi observer les usages réels, corriger les problèmes et construire progressivement une application fiable, utile et capable de s'étendre à l'international.

