# Pilote Cotonou - Runbook de validation

## Objectif

Effectuer à Cotonou la première recette terrain de SajdaWay, dont les contributions sont ouvertes dans tous les pays. Le pilote doit mesurer l'utilité réelle de la recherche, la précision des positions, la qualité des contributions et la capacité de modération.

## Règle sur les données

Les données actuellement présentes dans le seeder sont des données de démonstration. Elles ne doivent pas être présentées comme des mosquées vérifiées.

Une fiche réelle pourra être publiée uniquement après vérification par une source identifiable : visite terrain, responsable de la mosquée, source cartographique dont la licence autorise l'utilisation ou confirmation communautaire documentée.

Aucune donnée ne sera importée automatiquement en production sans vérification de la licence, de la position et de l'état du lieu.

## Préparation des données

Pour chaque mosquée candidate, le pilote doit collecter :

- nom public ;
- position confirmée ;
- quartier ou adresse ;
- source de l'information ;
- date de vérification ;
- nom de la personne ou de l'organisation ayant confirmé ;
- photo autorisée, si disponible ;
- statut de vérification ;
- commentaire éventuel sur l'accès ou les horaires.

Les coordonnées personnelles de la personne qui vérifie ne doivent pas être enregistrées dans la fiche publique.

## Scénarios terrain

### Recherche

1. Ouvrir l'application à Cotonou.
2. Refuser puis autoriser la localisation.
3. Rechercher une mosquée par quartier.
4. Vérifier l'affichage sur carte et dans la liste.
5. Ouvrir une fiche.
6. Vérifier la position et l'accès à l'itinéraire.

### Contribution

1. Créer un compte de test.
2. Ouvrir le parcours d'ajout.
3. Utiliser la position actuelle.
4. Déplacer le marqueur.
5. Ajouter une photo autorisée.
6. Soumettre la contribution.
7. Vérifier qu'elle n'apparaît pas dans la recherche publique avant modération.

### Modération

1. Se connecter avec un compte modérateur de test.
2. Consulter la file d'attente.
3. Vérifier le nom, la position, l'adresse et la photo.
4. Publier, demander une correction ou rejeter.
5. Vérifier la notification email attendue.
6. Vérifier que seule une contribution publiée apparaît publiquement.

### Signalement

1. Ouvrir une fiche publiée.
2. Signaler une position incorrecte ou une information obsolète.
3. Vérifier la présence du signalement dans la file de modération.
4. Traiter le signalement.
5. Vérifier la traçabilité de la décision.

## Critères de réussite

Le pilote est acceptable lorsque :

- les utilisateurs trouvent une mosquée sans assistance ;
- les permissions de localisation sont compréhensibles ;
- les positions sont suffisamment précises pour rejoindre le lieu ;
- une contribution en attente est invisible publiquement ;
- un modérateur peut prendre une décision complète ;
- les emails de workflow sont reçus ou leur échec est visible ;
- les photos non conformes sont rejetées ;
- aucun secret ou historique de déplacement n'est exposé ;
- les erreurs réseau et les réessais sont compréhensibles.

## Journal de terrain

Pour chaque test, consigner :

- date et appareil ;
- version de l'application ;
- zone testée ;
- scénario ;
- résultat attendu ;
- résultat observé ;
- anomalie ;
- gravité ;
- correction ou décision.

## Décision d'expansion

L'extension à une autre ville ne doit être décidée qu'après analyse des données, des signalements, des coûts, des délais de modération et des retours utilisateurs.


## Exploiter la file de courriels

Le pilote utilise le worker Laravel, le scheduler et le cache partagé en base. Aucun service de supervision payant n’est nécessaire. En exploitation, conserver la même clé applicative entre workers et utiliser le transport SMTP. Le transport de développement `log` peut enregistrer le contenu complet des courriels, y compris un code de récupération.

**Installation.** Sauvegarder la base, appliquer les migrations et redémarrer les workers via le superviseur du service. Pour la transition depuis M08-A, terminer les jobs déjà en file avec l’ancienne version avant la bascule. Leur chaîne de traitement sérialisée ne comporte pas la nouvelle protection. Garder le délai de réservation de la file database à 90 secondes au minimum. Le délai d’attente SMTP est de 15 secondes, celui du job de 45 secondes et le verrou expire après 60 secondes. Vérifier que le scheduler exécute `php artisan schedule:run` chaque minute et qu’un superviseur maintient `php artisan queue:work database` actif. Ne pas lancer de second scheduler pour la même instance.

**Contrôle.** Depuis backend, `php artisan mail:status` donne les nombres de notifications en file, en retard de plus de dix minutes, en échec et dont la remise est incertaine depuis deux minutes. La commande renvoie 1 lorsqu’une anomalie existe. Les identifiants affichés sont limités aux vingt premiers de chaque liste. Toutes les cinq minutes, le scheduler du pilote consigne `mail.queue.needs_attention` si le contrôle échoue. Surveiller ce signal hors de la file SMTP. Une file vide ne prouve pas que le scheduler ou le worker tourne.

**Reprise après refus.** Une connexion impossible ou un refus temporaire relance le travail après 30, 120 puis 600 secondes. Au quatrième échec, le travail reste dans les échecs Laravel. Un refus définitif du relais provoque un échec immédiat. Une fois la cause corrigée, reprendre uniquement le travail identifié avec `php artisan queue:retry UUID`, puis contrôler la file et le relais.

**Confirmation perdue ou worker interrompu.** Une tentative persistée empêche un second envoi tant que le résultat est inconnu. Rechercher dans les traces du relais le Message-ID formé de l’empreinte suivie de `@notifications.sajdaway.invalid`. Ce domaine sert uniquement à identifier le message. Si le relais confirme l’acceptation, exécuter `php artisan mail:resolve EMPREINTE accepted` puis retirer l’échec correspondant avec `php artisan queue:forget UUID`. Si le relais confirme le refus, utiliser `php artisan mail:resolve EMPREINTE rejected` puis `php artisan queue:retry UUID`. Sans réponse concluante, garder l’envoi bloqué. L’absence d’un résultat de recherche ne démontre pas un refus. La commande de rapprochement journalise la décision sans envoyer de message.

L’empreinte des envois confirmés reste dans le cache sept jours. Préserver le cache pendant les reprises. Ne pas rejouer en masse des échecs anciens ni supprimer la table des tentatives pendant un incident.

## Affecter un modérateur à un territoire

Dans le portail web, ouvrir **Territoires** avec un compte administrateur. Cotonou, Bénin est configuré à l’installation. Pour ajouter une zone, saisir la ville et le pays. Les variantes de casse, d’espacement et d’accents latins sont rapprochées pour éviter les doublons.

Dans **Gestion des accès**, ouvrir le compte modérateur. Sous **Territoire de modération**, choisir la ville, préciser le motif et enregistrer. Le transfert remplace l’affectation précédente. Choisir **Aucun territoire** suspend la visibilité sur les dossiers. L’historique du compte conserve l’auteur et le motif. Un changement de rôle efface l’affectation précédente. Après une promotion au rôle de modérateur, sélectionner le territoire dans ce même écran.

Le territoire d’un dossier provient de sa ville et de son pays déclarés. Un signalement suit le territoire de la fiche visée. Les administrateurs peuvent examiner tous les dossiers, y compris ceux dont la ville reste à configurer. Les modérateurs locaux accèdent au tableau de bord, au journal et aux dossiers de leur seule zone. Les rapprochements de doublons peuvent toujours citer une fiche déjà publique près d’une frontière. Le rattachement administratif par ville ne constitue pas une vérification GPS de l’entrée.

La migration rattache les lieux et les propositions existants à leur ville et pays, et affecte les anciens comptes de rôle modérateur à Cotonou. Redémarrer les workers après mise à jour. Les alertes créées avant cette version ne portent pas de territoire et sont écartées pour les modérateurs locaux.
