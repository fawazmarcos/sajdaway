# Registre des anomalies et des risques

Audit du 9 décembre 2026. Tous les écarts restent ouverts. Un défaut reproduit a fait l’objet d’un essai. Un constat de code décrit le chemin inspecté. Un risque requiert une vérification complémentaire. Le responsable technique tient ce registre et joint le test de régression avant de solder une ligne.

## Blocages prioritaires

### D01 · Installation propre · Reproduit · M01-01

Sur une extraction Git de 96930bb sans fichier local, Composer installe les dépendances. Le test de la page racine échoue faute de clé. Une clé éphémère révèle ensuite une erreur 500 liée au chemin de cache des vues. Après création des répertoires views et sessions de storage/framework et fourniture de la clé, 11 tests passent. La copie habituelle masque ces deux dépendances.

Le [workflow](../.github/workflows/ci.yml) ne prépare pas explicitement ces prérequis. Corriger la préparation et les instructions de démarrage puis exécuter T01 depuis une copie vierge. Ce constat local ne préjuge pas du résultat d’une exécution GitHub Actions particulière.

### D02 · Version mobile non reproductible depuis GitHub · Constat Git · M01-02

Au début de l’audit, HEAD et origin/main pointent sur 96930bb. Le retrait de moderation_page.dart, les formulaires, le stockage sécurisé, les illustrations et plusieurs tests sont des modifications locales. Les douze tests mobiles portent sur cette copie. Inventorier et relire le diff, inclure les fichiers nouveaux et vérifier le commit distant sur une copie distincte. Ne pas restaurer l’ancien client par-dessus le travail local.

### D03 · Décisions successives incohérentes · Reproduit · M01-03

Essai dans Laravel avec SQLite en mémoire, notifications simulées et compte modérateur de test. Une même contribution a reçu trois requêtes PATCH successives.

| Décision demandée | HTTP | Statut relu | Fiches publiques |
|---|---|---|---|
| Publication initiale | 200 | published | 1 |
| Archivage | 200 | archived | 1 |
| Nouvelle publication | 500 | published | 1 |

Le [contrôleur des contributions](../backend/app/Http/Controllers/Api/V1/ContributionController.php) enregistre la décision avant de créer la fiche. Il n’impose pas l’état initial et ne relie pas explicitement la nouvelle fiche à sa contribution. Une contrainte unique porte sur le nom, la ville et le pays. La dernière requête échoue après modification du statut. Une proposition archivée peut ainsi coexister avec une fiche encore publique.

Définir les transitions valides, conserver le lien avec la fiche, rendre la décision atomique et tracer son auteur. Tester le conflit et l’échec en cours de traitement avec T02. Le [traitement des signalements](../backend/app/Http/Controllers/Api/V1/ReportController.php) applique déjà une mise à jour conditionnelle avec réponse 409.

### D04 · Fichiers et décision partiellement enregistrés · Risque de code · M01-04

Le dépôt écrit la contribution avant les pièces jointes. La publication déplace chaque fichier et change son statut sans vérifier explicitement le résultat du déplacement. Une transaction SQL seule ne restaure pas un fichier. Tester une panne au deuxième fichier, prévoir une compensation et différer les notifications jusqu’au succès durable.

## Autres écarts par module

| ID | Observation et preuve | Risque et condition de sortie | Suivi |
|---|---|---|---|
| D05 | Le README présente PostgreSQL/PostGIS. Le profil local utilise SQLite et la CI configure SQLite. Flutter possède une URL HTTP locale par défaut. | Clarifier les environnements et empêcher une version distribuée de contacter une adresse de développement. | M01-05 · T01 |
| D06 | Les [routes API](../backend/routes/api.php) ne montrent pas de limite dédiée sur connexion, inscription ou contribution. La configuration locale de Sanctum renvoie une expiration nulle. | Définir et tester les limites, l’expiration et la révocation. Ne pas supposer une protection externe. | M02-02 · T03 et M05-01 · T06 |
| D07 | Le client efface le jeton avant de demander sa révocation. En cas de panne il prévient l’utilisateur sans reprise distante garantie. Aucune route de récupération d’accès dans l’API v1. | Prouver la fin effective de session et le parcours de récupération avant clôture. | M02-01 et M02-02 · T03 |
| D08 | [Recherche Laravel](../backend/app/Http/Controllers/Api/V1/MosqueController.php) chargée en mémoire puis filtrée et triée. Flutter envoie Cotonou sans coordonnées et ignore la distance. | Mesurer sur un jeu volumineux, borner les réponses et vérifier la cohérence carte/liste. | M03-01 et M03-02 · T04 |
| D09 | La [ressource publique](../backend/app/Http/Resources/MosqueResource.php) omet photos et identité. Le mobile reprend l’objet de liste et reconnaît la démonstration par le nom. | Une fiche retirée peut rester affichée. Vérifier la fraîcheur, les médias, le statut de démonstration et le consentement. | M04-01 · T05 |
| D10 | Signature, alerte de proximité et correction vérifiées en M05-D. Cotonou reste imposée avec une alerte de distance. M05-E permet de confirmer les homonymes distincts par API. | Valider le périmètre et les entrées sur place. Intégrer la comparaison au web en M07. | M05 · T06 et T07 |
| D11 | La validation limite formats et tailles. Le stockage des originaux ne prouve pas la suppression des données EXIF. M06-A conserve l’identifiant de la photo signalée et vérifie son appartenance à la fiche. | Contrôler les métadonnées, l’accès, les droits et le retrait ciblé. | M05-02 et M06-01 · T06 et T08 |
| D12 | Le [portail web](../backend/routes/web.php) protège la session depuis M07-A. La file web est paginée depuis M07-C. Le journal M07-E conserve les décisions successives. M07-F borne les deux files API à 25 éléments. | Aucun appel mobile à ces files. Vérifier la pagination des éventuels clients externes avant déploiement. | M07-01 et M07-02 · T09 |
| D13 | Les quatre notifications passent par une file chiffrée. La recette SMTP locale M08-A couvre les doublons en fonctionnement normal. | Recette M08-B réussie. Au déploiement, connecter la supervision du scheduler et vérifier la délivrabilité externe. | M08-01 et M08-02 · T10 |
| D14 | La permission moderate couvre moderator et admin. Le [registre des candidats](data/README.md) contient 16 lignes à vérifier. | Prouver la séparation administrative et les sources terrain avant ouverture. | M09-01 et M10-01 · T11 et T12 |

Pour chaque correction, ajouter la date, le test avant et après, le commit, le responsable de revue et le résultat. Conserver l’historique en cas de réouverture.

## Historique de résolution · 9 décembre 2026

D01 et D02 ont été corrigés dans 8a1d6eb, avec clone vierge et CI réussie. D05 est traité pour la configuration locale et la protection de l’URL mobile. La qualification d’un hébergement réel reste à réaliser avant lancement.

D03 et D04 sont corrigés sur SQLite pour les scénarios T02 dans le commit de cette entrée. Voir [PublicationIntegrityTest](../backend/tests/Feature/PublicationIntegrityTest.php) et le [registre](SPRINT_TRACKING.md). Le nettoyage compensatoire couvre les annulations SQL normales. Une interruption brutale du processus ou un échec du nettoyage lui-même peut nécessiter une réconciliation des fichiers privés. Le suivi de ce risque résiduel relève de M05-02. D06 à D14 restent ouverts.

## M02-A · 9 décembre 2026

D06 est traité pour les limites d’inscription et de connexion et pour l’expiration des jetons. La limitation spécifique des dépôts reste rattachée à M05. Pour D07, le mobile distingue suppression locale et confirmation distante, avec reprise persistante. La récupération de compte reste ouverte en M02-B. La suppression de l’application avant reprise peut empêcher la révocation distante. La limite de 30 jours reste applicable côté Laravel.

## M02-B · 9 décembre 2026

D07 dispose désormais du parcours de récupération. La notification est chiffrée dans la file et contrôlée avant envoi. Le test traite une tâche de la file en base et utilise un transport en mémoire. Le transport SMTP et la boîte de réception restent à vérifier en M02-C. D13 reste ouvert pour les notifications de modération.

## M03-A · 9 décembre 2026

D08 reste partiellement ouvert. Le filtre géographique SQL précède le calcul exact. Sur une base SQLite temporaire de 50 000 fiches fictives espacées de 0,001 degré en latitude le long du même méridien, une requête locale par rayon a renvoyé 17, 89 et 550 résultats pour 1, 5 et 50 km, dans l’ordre attendu. Temps observés de 249 ms au premier appel, puis 27 et 48 ms. Ces mesures ponctuelles ne représentent ni une charge concurrente ni une zone dense. Borner les réponses et tester la pagination en M03-B.

## M03-B · 9 décembre 2026

D08 dispose d’une pagination par curseur, d’index et d’un tri calculé en base. Sur SQLite temporaire, 50 000 lieux fictifs concentrés dans un rectangle de quelques kilomètres. Les cinq premières pages de 20 ont renvoyé 100 identifiants distincts dans chaque mode. Temps HTTP locaux en millisecondes pour la zone (263, 25, 24, 24, 24) et la proximité (71, 91, 90, 91, 94). La première requête de zone inclut le démarrage à froid. La migration a été annulée et réappliquée sur cette base. Ces observations ne valident ni PostgreSQL ni une charge concurrente. La proximité recalcule les distances des candidats à chaque page.
