# Exigences produit

## 1. Exigences générales

SajdaWay doit être une application mobile gratuite, simple d'accès et utilisable par des personnes qui ne connaissent pas encore leur quartier ou leur ville.

L'application doit être conçue pour fonctionner dans plusieurs pays, mais son lancement doit commencer dans une zone limitée afin de contrôler la qualité des informations.

## 2. Recherche d'une mosquée

L'utilisateur doit pouvoir consulter les mosquées proches de sa position lorsque l'autorisation de localisation est accordée.

L'utilisateur doit également pouvoir rechercher une ville ou déplacer la carte vers une autre zone sans partager sa position actuelle.

Les résultats doivent être compréhensibles. Chaque résultat doit présenter au minimum le nom du lieu, sa distance approximative lorsqu'elle est calculable et un indicateur de fiabilité ou de dernière vérification lorsque l'information est disponible.

L'absence de résultat, une connexion lente ou une erreur de service doivent être expliquées clairement, avec une possibilité de réessayer.

## 3. Fiche d'une mosquée

Une fiche doit pouvoir présenter le nom, l'emplacement, l'adresse disponible, les photos validées, les informations pratiques, la date de dernière vérification et un accès à l'itinéraire.

Les informations manquantes doivent être signalées comme telles. L'application ne doit pas inventer une information ou présenter une donnée non vérifiée comme officielle.

## 4. Ajout d'une mosquée

L'utilisateur doit pouvoir proposer une nouvelle mosquée depuis l'application.

Avec son consentement, l'application peut utiliser sa position pour aider à positionner le lieu. Cette position doit être affichée sur une carte avant l'enregistrement afin que l'utilisateur puisse la confirmer ou la déplacer.

L'utilisateur doit pouvoir saisir le nom et les informations qu'il connaît, ajouter des photos et choisir la visibilité de son identité.

La contribution doit être enregistrée avec un statut permettant son suivi et sa modération. L'application doit avertir l'utilisateur si un lieu similaire existe déjà à proximité.

## 5. Identité et confidentialité

Le contributeur doit pouvoir choisir entre une contribution anonyme, un pseudonyme ou un profil visible.

L'anonymat public ne doit pas empêcher la plateforme de conserver les informations nécessaires à la sécurité et à la modération.

La position utilisée pour une recherche ne doit pas être publiée. L'application ne doit pas conserver par défaut l'historique des déplacements ou des lieux consultés.

La demande de localisation doit être contextualisée et expliquée. Le refus de permission ne doit pas rendre l'application inutilisable : la recherche par ville ou par carte doit rester possible.

## 6. Modération

Tout utilisateur doit pouvoir signaler une fiche incorrecte, un doublon, une mosquée fermée, une mauvaise position, une photo inappropriée ou un contenu abusif.

Les modérateurs doivent pouvoir examiner un signalement, demander une correction, publier, rejeter, masquer ou archiver une contribution.

Les décisions importantes doivent être traçables. Les règles de modération doivent être compréhensibles et appliquées de façon cohérente.

La plateforme doit limiter les abus répétitifs sans bloquer inutilement les contributions légitimes.

## 7. Responsables de mosquées

Un responsable doit pouvoir demander la revendication d'une fiche selon une procédure de vérification à définir.

La revendication doit permettre de confirmer les informations publiques, mais elle ne doit pas supprimer le droit de la communauté à signaler une erreur.

La plateforme ne doit pas présenter une fiche comme officiellement certifiée si seule l'identité d'un responsable a été vérifiée.

## 8. Photos

Les photos doivent respecter des limites de format et de taille. Les informations techniques inutiles ou sensibles doivent être supprimées lorsque cela est nécessaire.

Les utilisateurs doivent être informés qu'ils ne doivent publier que des images qu'ils ont le droit de partager.

Une photo doit pouvoir être signalée et retirée lorsqu'elle est inappropriée, trompeuse ou contraire aux règles du service.

## 9. Qualité des données

La plateforme doit distinguer une contribution nouvelle, une information confirmée par la communauté, une fiche revendiquée par un responsable et une information vérifiée par la modération.

Une mosquée fermée ne doit pas être supprimée sans trace. Elle doit pouvoir être marquée comme fermée ou archivée.

Les doublons doivent être détectés, examinés et regroupés avec prudence.

La date de dernière vérification doit être visible lorsque c'est pertinent.

## 10. Accessibilité et expérience

L'application doit rester lisible sur les petits écrans. Les textes longs, les erreurs, les états vides et les chargements doivent être traités proprement.

Les actions importantes doivent être compréhensibles, accessibles au clavier lorsque le contexte le permet et accompagnées d'un retour visuel ou textuel.

L'application doit prévoir au minimum les états de chargement, de succès, d'erreur, d'absence de résultat et de nouvelle tentative.

## 11. Sécurité

Les entrées utilisateur doivent être validées. Les permissions doivent être contrôlées côté serveur. Les fichiers doivent être vérifiés avant stockage.

Les tokens, secrets et clés de service ne doivent jamais être intégrés dans le dépôt ou exposés dans l'application.

Les actions sensibles doivent être protégées contre le spam, l'usurpation, l'accès à une ressource qui ne devrait pas être visible et les modifications non autorisées.

Les journaux ne doivent pas contenir de secrets ni de données de localisation personnelle inutiles.

## 12. Critères d'acceptation du MVP

Le MVP sera considéré comme acceptable lorsque :

- un utilisateur peut trouver une mosquée proche ou dans une autre ville ;
- il peut consulter une fiche compréhensible et lancer un itinéraire ;
- il peut ajouter une mosquée avec une position confirmée ;
- il peut choisir la visibilité de son identité ;
- il peut signaler une erreur ou un abus ;
- un modérateur peut traiter une contribution et conserver une trace de sa décision ;
- les données personnelles et la position de l'utilisateur ne sont pas exposées inutilement ;
- les parcours principaux disposent de tests et d'états d'erreur ;
- l'application a été testée dans une zone pilote réelle.

