# Plan de recette et de non-régression

Chaque essai est associé au [backlog](PRODUCT_BACKLOG.md). Utiliser des comptes fictifs distincts, des images de test autorisées et un transport de courrier isolé. Ne jamais exécuter les scénarios destructifs sur la base du pilote. Aucun secret, jeton ou historique GPS dans les preuves. Consigner date, commit, environnement, résultat attendu, observation et anomalie.

## Contrôles exécutables

Dans backend avec les dépendances installées et une clé de test éphémère, sur une copie isolée sans cache de configuration, lancer les commandes suivantes.

```sh
composer validate --strict --no-check-publish
vendor/bin/pint --test
APP_ENV=testing DB_CONNECTION=sqlite DB_DATABASE=:memory: DB_URL='' MAIL_MAILER=array QUEUE_CONNECTION=sync CACHE_STORE=array SESSION_DRIVER=array php artisan test
```

Dans frontend après installation des dépendances, exécuter la même séquence que le contrôle mobile local.

```sh
dart format --output=none --set-exit-if-changed .
flutter analyze --no-pub
flutter test --no-pub -r expanded
```

## Matrice de recette

| ID | Préparation et action | Résultat attendu | État de preuve au 9 décembre |
|---|---|---|---|
| T01 | Extraire le commit dans un dossier vide, installer les dépendances, lancer les deux suites puis démarrer l’API et le mobile. Refaire sur la CI. | Même résultat sans fichier privé ni dossier préparé à la main. | Échec sur extraction Laravel. Mobile testé uniquement sur copie de travail. |
| T02 | Créer un dépôt pending avec deux fichiers. Tester deux décisions concurrentes, un rejeu, un retrait et une panne du stockage. | Une seule décision valide, conflit explicite, aucune écriture partielle, avis unique après succès. | Défaut reproduit en séquence D03. Concurrence et panne à tester. |
| T03 | Deux comptes A et B. Inscription, connexion A, relance, ajout puis signalement. Expirer le jeton pendant la saisie. Couper le réseau à la déconnexion et tester un accès de B aux données de A. | Reprise sans saisie inutile, brouillon conservé, consentement avant renvoi, accès privé protégé, révocation contrôlée. | [Recette M02-C](RECETTE_MOBILE_CONTRIBUTEUR.md) effectuée sur API et simulateur. Appareils physiques et acceptation en attente. |
| T04 | Autoriser puis refuser la position. Chercher un quartier et une autre zone, inverser l’ordre de réponse, simuler lenteur et absence de résultat. | Distance et ordre exacts, liste et carte cohérentes, dernière recherche retenue, relance possible sans GPS. | Rayon testé côté API. Recherche temporisée et réponse tardive testées sur mobile. |
| T05 | Ouvrir une fiche, la retirer côté serveur, rouvrir. Comparer photos validées, absentes et privées. Tester un itinéraire sans application compatible. | Seule la fiche publiée à jour apparaît. L’itinéraire conduit à l’entrée ou une aide s’affiche. | Tests et essais sur simulateurs documentés en T05. Entrées réelles à confirmer. |
| T06 | Sur iOS et Android, refuser puis autoriser GPS et caméra. Corriger le point. Choisir puis retirer une photo. Tester 0, 1, 5 et 6 fichiers, une image de plus de 5 Mo, un faux JPEG et des coordonnées hors pilote. | Dépôt valide en 202 et privé, aucun envoi sans choix du point. Côté API, fichiers invalides rejetés en 422 et requête trop volumineuse gérée. | GPS et multipart simulés. Stockage Laravel simulé. Appareils physiques à vérifier. |
| T07 | Tester les trois visibilités, deux lieux proches, un homonyme, une correction et son renvoi. Contrôler mine et la fiche publique depuis un autre compte. | Identité conforme, doublon signalé, historique limité au propriétaire, publication après décision seulement. | M05-C automatisé. Recette croisée sur appareils ouverte. |
| T08 | Ouvrir puis annuler le panneau, changer le motif, envoyer les six valeurs, dépasser 2 000 caractères, tenter une fiche cachée et deux décisions. | Saisie conservée, 202 valide, 422 invalide, 404 cachée, 403 sans droit de revue, 409 au second traitement. | Dépôt et ciblage vérifiés en M06-A. Suivi personnel vérifié en M06-B. M06-C validée localement. Réception externe à confirmer. |
| T09 | Accéder directement aux pages et actions sans droit, avec session expirée, puis comme modérateur. Parcourir plusieurs pages sur téléphone et ordinateur. | Session web et CSRF vérifiés, accès refusés, décisions motivées, historique lisible. | Accès vérifié en M07-A. Indicateurs validés en M07-B. Propositions vérifiées en M07-C. Signalements vérifiés en M07-D. Journal vérifié en M07-E. Recette intégrée locale validée en M07-F. |
| T10 | Exécuter la file sur un serveur de courrier de test, provoquer une erreur puis relancer le worker. | Destinataires et contenu exacts, un avis par événement, échec traçable, reprise observable. | Remise, échecs et reprise vérifiés sur SMTP local en M08-A et M08-B. |
| T11 | Retirer un rôle, changer de territoire, tester une URL directe avec un autre compte. | Aucun privilège résiduel ni modification hors périmètre. | Rôles vérifiés en M09-A et cloisonnement territorial vérifié en M09-B. |
| T12 | Suivre le [protocole terrain](PILOT_COTONOU_RUNBOOK.md), vérifier le registre, les droits photo et la restauration d’une sauvegarde isolée. | Chaque lieu ouvert dispose d’une preuve et aucune démonstration n’est confondue avec un lieu réel. Décision de lancement consignée. | Aucun candidat marqué verified dans le CSV audité. |

## Reproduire les deux blocages de M01

**T01.** À la racine, créer un dossier temporaire neuf. Les commandes ci-dessous reproduisent la situation de départ sur le commit audité. Les éventuelles variables privées du poste doivent rester hors du processus. Pour tester le correctif futur, remplacer le commit de référence par le nouveau commit et suivre les instructions livrées.

```sh
audit_dir=$(mktemp -d)
git archive 96930bb backend docs/data | tar -x -C "$audit_dir"
cd "$audit_dir/backend"
composer install --no-interaction --prefer-dist --no-progress
export APP_ENV=testing DB_CONNECTION=sqlite DB_DATABASE=:memory: DB_URL='' MAIL_MAILER=array
php artisan test
export APP_KEY="base64:$(openssl rand -base64 32)"
php artisan test
mkdir -p storage/framework/views storage/framework/sessions storage/framework/cache/data
php artisan test
```

Résultat observé sur les trois essais successifs de la copie isolée, 10 tests sur 11 puis 10 sur 11 puis 11 sur 11. Le premier échec concerne la clé, le deuxième le chemin du cache des vues. Le dernier essai explique le défaut et ne corrige pas le dépôt.

**T02.** Dans un test Laravel avec SQLite en mémoire et notifications simulées, créer un contributeur, une proposition en attente et un modérateur. Envoyer sur la même URL PATCH /api/v1/moderation/contributions/{id} les trois statuts published, archived, published, avec une note à chaque fois. Relire le statut et compter les fiches publiques après chaque requête. Comparer au [constat D03](TECHNICAL_DEBT.md). Tester séparément le double clic avec deux opérateurs sur le moteur cible, car la séquence SQLite ne démontre pas la sûreté concurrente.

Pour les parcours visuels, joindre une capture anonymisée du succès et d’un échec sur petit écran, vérifier le retour arrière, le clavier, le lecteur d’écran et le texte agrandi. Un simulateur ne valide pas la précision GPS terrain.

## T02 · Contrat API après consolidation

Toutes les routes ci-dessous demandent un jeton Sanctum et le rôle moderator ou admin. Un utilisateur non connecté reçoit 401, un contributeur sans droit de revue reçoit 403 et un identifiant absent donne 404 pour un modérateur.

- PATCH /api/v1/moderation/contributions/{id} accepte status parmi published, archived, needs_correction et rejected, avec moderator_note facultative de 2 000 caractères au plus. Seul pending peut changer. Succès 200, décision répétée ou collision de nom dans la même ville et le même pays 409, photo absente ou taille incohérente 503. Une publication échouée laisse la proposition en attente.
- PATCH /api/v1/moderation/mosques/{id}/withdraw exige un corps JSON tel que `{"reason":"Fermeture confirmée"}`. Motif absent ou dépassant 2 000 caractères 422, succès sans contenu 204, nouvelle tentative 409. Relire la fiche publique après succès doit renvoyer 404. Le statut historique de la contribution reste published. La fiche et les photos liées passent à archived. Le motif de retrait reste interne.
- POST /api/v1/contributions conserve le contrat multipart avec photos[] et réponse 202. Un échec d’écriture renvoie 503. Les originaux restent sur le disque privé local, à chemin stable. La visibilité dépend des statuts et aucun lien public direct ne doit être fourni.

La migration add_source_and_withdrawal_to_mosques_table ajoute une référence unique nullable et les informations de retrait. Ne pas déduire la provenance des anciennes fiches à partir du nom. Avant tout retour arrière, sauvegarder la base et les traces de retrait. En environnement isolé, si cette migration est bien la dernière, utiliser `php artisan migrate:rollback --step=1` puis `php artisan migrate`. La suppression des colonnes perd leurs valeurs. En présence de décisions réelles, privilégier une correction en avant.

## T03 · Contrat de session mobile M02-A

Sous /api/v1, envoyer Accept application/json et conserver les jetons uniquement dans le stockage sécurisé. Les routes protégées attendent Authorization avec le schéma Bearer.

| Action | Contrat |
|---|---|
| POST /auth/register | name, email, password, password_confirmation et contributor_visibility facultative. Compte contributeur anonyme par défaut. Réponse 202 avec status=email_verification_required. Un code à six chiffres expire après dix minutes. POST /auth/login avec email, password et verification_code confirme l’adresse et ouvre la session (200). Pour renvoyer le code, utiliser resend=true avec les identifiants, au plus une fois par minute. |
| POST /auth/login | email et password. Succès 200. Erreur 422 identique pour adresse inconnue et mot de passe incorrect. |
| GET /auth/session | Renvoie user.id et expires_at sans renvoyer le jeton. Permet la mise à niveau des anciennes sessions. |
| POST /auth/logout | Révoque le jeton présenté uniquement. Succès 200. Le client considère également 401 comme une session terminée. |

L’inscription et la connexion renvoient user, token et expires_at en UTC avec interdiction de mise en cache. Les erreurs de validation donnent 422. Par minute, limiter les inscriptions à 5 par IP et les connexions à 5 par couple adresse normalisée et IP, avec un plafond global de 30 par IP. Ces quotas incluent les tentatives réussies. La réponse 429 comporte Retry-After.

Les jetons sont invalides après 30 jours depuis leur création, anciens jetons inclus. La purge quotidienne retire les jetons expirés depuis plus de 24 heures. L’invalidation reste effective sans purge. Exécuter le planificateur Laravel pour la maintenance, avec php artisan schedule:work en local ou schedule:run chaque minute sur serveur.

À la déconnexion hors ligne, la clé active est supprimée et le jeton est conservé séparément dans le coffre uniquement pour sa révocation. La tentative est répétée au lancement, au retour au premier plan et après connexion. Le serveur peut encore accepter ce jeton tant que la révocation n’est pas confirmée et que sa durée de validité n’est pas écoulée.

En recette matérielle, quitter puis relancer avec la même URL d’API, déclencher une expiration pendant un brouillon, essayer un autre compte et vérifier le refus. Réessayer avec le compte initial. Vérifier la saisie et l’absence de renvoi automatique. En mode avion, se déconnecter puis relancer. Rétablir le réseau, remettre l’app au premier plan et vérifier le refus du jeton précédent sur le serveur.

## T03 · Profil et récupération M02-B

Les routes ci-dessous utilisent le préfixe `/api/v1/auth` et acceptent du JSON. Les trois premières exigent le jeton Sanctum. Toute erreur de saisie renvoie 422 avec les erreurs par champ, une session invalide renvoie 401 et une limite dépassée renvoie 429.

| Route | Données et résultat |
| --- | --- |
| GET /profile | 200 avec name, email, pseudonym et contributor_visibility. |
| PATCH /profile | name, pseudonym facultatif sauf en mode pseudonym, contributor_visibility parmi anonymous, pseudonym et public. 200 après enregistrement. Adresse et rôle protégés. |
| PUT /password | current_password, password et password_confirmation. 200 après révocation des jetons mobiles et du code de récupération. |
| POST /forgot-password | email. 202 identique pour une adresse connue ou inconnue. Un code par minute au maximum par compte. |
| POST /reset-password | email, token copié depuis le courriel, password et password_confirmation. 200 après révocation. Code à usage unique valable 60 minutes. |

Les trois routes de mot de passe autorisent chacune cinq tentatives par minute par adresse IP pour la récupération et par utilisateur pour la modification. Exemple de mise à jour du profil avec PATCH /profile.

```json
{"name":"Amine","pseudonym":"Voyageur","contributor_visibility":"pseudonym"}
```

Le dépôt accepte visibility à anonymous ou au mode confirmé du profil. La liste et le détail des mosquées exposent signature, chaîne ou null. Les fiches antérieures à la migration restent sans signature. Une fiche déjà chargée sur un autre appareil nécessite une actualisation.

Pour une installation existante, appliquer `php artisan migrate` et faire tourner `php artisan queue:work` avec le transport prévu. Redémarrer les workers après mise à jour. Ne jamais publier le code dans les preuves de recette.

En M02-C, utiliser deux comptes de test et deux appareils. Publier une fiche signée et une anonyme. Vérifier depuis le second compte la modification du pseudonyme, le retrait et l’absence de réapparition après réactivation. Contrôler l’arrivée du code dans la boîte de test, le collage sur téléphone, la reconnexion avec le nouveau mot de passe, le refus des anciens jetons et la conservation de la session du second compte. Vérifier le clavier, les erreurs réseau et la déconnexion hors ligne.

## T04 · Proximité à Cotonou · 9 décembre 2026

Recette technique par Codex. Sur l’API locale, point de démonstration 6,37 N et 2,42 E. Les trois essais ont donné les résultats attendus.

| Rayon | Fiches de démonstration par distance croissante |
| --- | --- |
| 1 km | Aucune |
| 2 km | Zongo (1,31 km) |
| 5 km | Zongo (1,31 km), Cotonou Centre (3,18 km), Akpakpa (3,90 km) |

Sur le simulateur iPhone 17 Pro Max, le point a été injecté dans le client de recette. Le serveur local a calculé les distances. Les captures montrent [l’accueil](recette/m03/m03-home.png), [le consentement](recette/m03/m03-sheet.png), [la liste](recette/m03/m03-near.png) et [la carte](recette/m03/m03-map.png). Le GPS matériel reste à vérifier.

Les tests Flutter couvrent le refus, le service désactivé, l’annulation avant une réponse tardive, la recherche manuelle, le changement de rayon, le passage à la carte et la reprise après une réponse 503. Laravel couvre les coordonnées invalides, la non-publication, le tri, le filtrage et les limites géographiques.

Sur iOS et Android physiques, depuis un point connu, vérifier le consentement système, la position approximative, la précision indiquée et le renouvellement après déplacement. Refuser puis réautoriser depuis les réglages. Comparer la liste avec la carte et contrôler le retour sans GPS. Utiliser des fiches validées pour juger la pertinence sur le terrain.

## T04 · Recherche par ville et zone · 9 décembre 2026

Recette M03-B exécutée par Codex. L’iPhone 17 Pro Max simulé a utilisé une base isolée de 25 lieux fictifs. Les captures montrent [l’accueil](recette/m03/m3b-home.png), [le changement de ville](recette/m03/m3b-cities.png) et [le regroupement des repères](recette/m03/m3b-map.png). La capture de Porto-Novo précède la précision « à Cotonou » ajoutée au bouton de proposition hors du pilote. Les données de test ne sont pas dans la base du pilote.

Les tests de widgets couvrent le déplacement puis la confirmation de la zone, la carte vide, le changement de ville, l’ouverture de deux fiches superposées, la reprise après erreur, le double chargement et la réponse tardive. Les tests Laravel couvrent les villes homonymes, la publication, les limites géographiques, les curseurs invalides, les distances égales et la suppression d’une ligne avant le curseur.

Pour la clôture M03-C, vérifier sur iOS et Android physiques les gestes de carte, le clavier et le retour de détail, puis les autorisations GPS et le passage hors ligne pendant le chargement. Confirmer la précision sur place avec des fiches vérifiées.

## T04 · Revue de clôture M03-C · 9 décembre 2026

Sur l’iPhone 17 Pro Max simulé sous iOS 26, l’autorisation de localisation était absente (`denied`). Depuis le [choix du rayon](recette/m03/m3c-sheet.png), l’action « Continuer sans GPS » a permis de consulter la [carte des trois fiches de démonstration](recette/m03/m3c-map.png). Les captures proviennent d’un parcours Flutter instrumenté sur l’API locale. L’application standard a ensuite été relancée.

La pagination par lots d’une fiche a reproduit la liste dans le même ordre, sans doublon. La recherche « Zongo » a renvoyé une fiche et une recherche sans correspondance a renvoyé une liste vide. La zone englobant la ville a donné trois résultats. Pour le point fictif (6,37° N, 2,42° E) et un rayon de 5 km, les distances renvoyées étaient de 1,31 km, 3,18 km et 3,90 km. Dix lectures successives de la liste de Cotonou sur la boucle locale ont pris 8,6 ms en médiane et 45,9 ms au maximum. Ce relevé sur trois fiches ne mesure ni le réseau mobile ni la fluidité d’affichage.

Six tests Flutter couvrent les réponses tardives pendant la frappe, les suggestions de ville obsolètes, le cadrage après un aller-retour carte/liste, le rechargement du fond de carte sans nouvelle recherche, la reprise après coupure pendant la pagination et le retour de fiche sur un écran de 320 × 568 avec texte à 160 % et clavier simulé. Les pannes sont injectées.

### Contrôles terrain en attente

Sur un iPhone et un Android à Cotonou, consigner le modèle, la version système, le résultat et toute anomalie pour chaque essai.

1. Refuser la localisation, poursuivre sans GPS puis l’autoriser dans les réglages et actualiser. Vérifier le classement depuis deux entrées de mosquées confirmées sur place. Comparer les distances à vol d’oiseau et relever la précision annoncée.
2. Déplacer et zoomer la carte, passer en liste, revenir et confirmer la zone. Ouvrir une fiche, revenir puis saisir un quartier avec le clavier ouvert. Vérifier le cadrage, la lisibilité et la fluidité.
3. Couper le réseau pendant le chargement d’une page puis pendant celui du fond de carte. Rétablir la connexion et réessayer. Vérifier que les fiches déjà chargées restent accessibles sans doublon.

## T05 · Consultation M04-A · 9 décembre 2026

Sur l’iPhone 17 Pro Max simulé, le parcours instrumenté a ouvert la [fiche de démonstration d’Akpakpa](recette/m04/m04a-akpakpa.png) depuis la liste de l’API locale. L’image porte la mention « Illustration ».

Une seconde exécution a utilisé une base SQLite et un stockage privés temporaires, avec les notifications simulées. Le flux Laravel a publié une contribution fictive signée « Soleil » avec deux illustrations WebP du projet. Le simulateur a affiché les JPEG de la [première vue](recette/m04/gallery1.png), puis de la [seconde vue](recette/m04/gallery2.png) après activation du bouton suivant. Aucun lieu de test supplémentaire n’a été publié dans le pilote.

Les tests Flutter couvrent la réouverture après révocation de la signature, le retrait et le retour à la recherche, la perte du réseau, une réponse portant un autre identifiant, la fermeture en cours de chargement, le changement de coordonnées et la reprise d’une photo en erreur. Les tests Laravel vérifient notamment la confidentialité des originaux, les références étrangères, les statuts de publication, le retrait après mise en cache, les dimensions et le réencodage.

Sur téléphone physique, vérifier encore le zoom tactile, les photos portrait issues de la caméra, le réseau mobile et le retour depuis l’application de navigation. Les essais d’itinéraire appartiennent à M04-B.

## T05 · Itinéraire M04-B · 9 décembre 2026

La fiche fictive d’Akpakpa a servi de référence sur l’API locale. Elle indique 6,3608° N et 2,4541° E. Aucun départ GPS réel n’a été utilisé.

| Environnement | Résultat observé |
| --- | --- |
| iPhone 17 Pro Max simulé, iOS 26 | Le [panneau](recette/m04/itineraire-ios.png) indique la destination et le caractère fictif du lieu. Le parcours instrumenté ouvre Plans. Au retour, la fiche est visible derrière la demande de localisation de Plans. Aucun accès accordé. Le calcul et le point final dans Plans restent à vérifier. |
| Android 15, émulateur temporaire API 35 | Après un premier échec de chargement, « Réessayer » affiche les trois fiches. Le [panneau](recette/m04/itineraire-android.png) ouvre Google Maps. L’intention Android contient la destination attendue et Maps affiche 6.3608000,2.4541000. La remise au premier plan retrouve [la fiche ouverte](recette/m04/retour-android.png). |
| Tests de widgets | Sept tests couvrent les liens exacts sans origine, les refus et exceptions, la copie et son échec, le double appui, la fermeture anticipée, le délai dépassé, la mise à jour des coordonnées et le blocage des positions invalides. Le parcours d’erreur est vérifié à 320 × 568 avec le texte à 160 %. |

### Validation à Cotonou

Choisir une fiche publiée dont un responsable local a confirmé l’entrée. Depuis un iPhone puis un Android, comparer le point proposé à la porte accessible, vérifier l’arrivée à pied et revenir à la fiche. Tester aussi Google Maps sur iPhone et le passage par le navigateur sans application dédiée. Consigner le modèle, le système, l’application, la date et l’écart observé sans enregistrer le point de départ personnel. En cas d’écart, signaler la position incorrecte et reprendre l’essai après correction.

## T06 · Position de l’entrée et doublons M05-A · 9 décembre 2026

Sur l’iPhone 17 Pro Max simulé, une mesure injectée à Akpakpa avec une précision de 7 m a permis de vérifier [le placement](recette/m05/m5-pin.png), [la suggestion issue de l’API locale](recette/m05/m5-review.png) puis [la confirmation](recette/m05/m5-ok.png). La recherche a utilisé la fiche fictive publiée. Aucun dépôt dans la base du pilote.

Les tests Flutter couvrent le refus du GPS, la reprise après les réglages, le placement manuel prioritaire, le double appui, la reprise réseau, la réponse obsolète, la confirmation après modification, les délais GPS et réseau, la correction hors zone et cinq suggestions sur un écran de 320 × 568. Le parcours de dépôt utilise une réponse 202 simulée. Le test Laravel de proximité contrôle le seuil avant arrondi et exclut les lieux en attente ou archivés.

Sur un iPhone et un Android physiques à Cotonou, relever la précision devant une entrée vérifiée et corriger le point. Refuser la localisation puis revenir des réglages. Vérifier la proposition sur une rue comportant deux lieux distincts, puis couper le réseau avant la confirmation. Contrôler que le brouillon est conservé et que seule l’entrée confirmée est déposée. Évaluer les seuils de 100 m et 20 km avec le responsable du pilote.

## T06 · Photos et formulaire M05-B · 9 décembre 2026

Sur iPhone 17 Pro Max simulé, la recette utilise un compte temporaire, une base SQLite isolée et un transport de courriel en mémoire. Le GPS et les deux images WebP de la galerie sont simulés. Le formulaire, la conversion, la permutation, le dépôt HTTP et le stockage Laravel sont réels.

Après permutation, les empreintes visuelles des JPEG correspondent aux sources 2 puis 1. Les deux fichiers sont sans EXIF. La proposition et les photos restent en attente. La liste publique est vide et la lecture publique de la photo renvoie 404. Les tests Laravel couvrent aussi cinq fichiers valides et le rejet du lot entier pour un sixième fichier, un dépassement de taille ou une image invalide.

Consulter le [choix de la source](recette/m05/m5b-source.png) et la [sélection réordonnée](recette/m05/m5b-photos.png).

### À vérifier sur appareils physiques

1. Sur iOS et Android, refuser puis rétablir la permission caméra, annuler puis reprendre une prise et vérifier le retour depuis les réglages.
2. Vérifier la sélection limitée, une photo HEIC sur iPhone, une image tournée et une galerie de cinq photos. En cas de format non converti par le système, vérifier le message de refus.
3. Interrompre le processus pendant la sélection Android. Rouvrir le formulaire avec le même compte, vérifier les photos, reconfirmer le point puis envoyer une seule fois. Répéter avec un autre compte et vérifier qu’aucune donnée ne réapparaît.
4. Tester un lot volumineux sur connexion mobile lente et vérifier la conservation des saisies après une erreur réseau.

## T07 · Suivi et corrections M05-C · 9 décembre 2026

Les tests Laravel vérifient les trois modes de signature, le cloisonnement des comptes, la pagination, les motifs obligatoires, les versions obsolètes, les doubles renvois, la gestion du lot photo et le retrait public. Les notifications sont simulées. Les tests Flutter utilisent un client HTTP de test pour ouvrir le suivi depuis le profil, reconfirmer le point, renvoyer anonymement et actualiser le statut. Une panne en deuxième page conserve la première et permet de reprendre la lecture.

La [capture sur iPhone 17 Pro Max](recette/m05/m5c-history.png) utilise quatre propositions fictives. La recette M05-D doit relier les deux applications avec deux comptes, vérifier la réception des courriels sur une boîte de test autorisée et reprendre les contrôles physiques de T06. Vérifier également le cas de deux lieux proches et d’un homonyme à Cotonou.

## T06 et T07 · Recette intégrée M05-D · 9 décembre 2026

**Décision de recette technique.** Les deux cycles de correction ont abouti. La validation physique et l’acceptation par le porteur restent ouvertes. Les captures ci-dessous sont issues du simulateur connecté à Laravel.

### Reproduction

Sur une instance isolée, utiliser une base SQLite vierge, un stockage privé temporaire, une file en base et un récepteur SMTP local sans relais. Contrôler les chemins effectifs et le serveur SMTP avant tout envoi. Exécuter les migrations, annuler la dernière avec `php artisan migrate:rollback --step=1`, puis la réappliquer. Prévoir deux auteurs, un compte témoin et un modérateur. Aucune action sur les comptes du pilote.

1. Déposer anonymement deux illustrations réordonnées au point fictif 6,3700 N et 2,4200 E. Vérifier la liste publique vide et l’absence de proposition chez le témoin. Le témoin reçoit 403 en essayant de modérer.
2. Depuis l’API de modération, demander de préciser le nom. Ouvrir [Mes contributions](recette/m05/m5d-history.png), modifier le nom, reconfirmer le point et conserver les photos. Vérifier [le retour en attente](recette/m05/m5d-pending.png) sur le même identifiant, à la révision 2.
3. Tenter une publication en révision 1 (409), puis publier la révision 2 et répéter la décision (409). Contrôler une seule fiche publique, aucune signature et deux JPEG sans EXIF. Les images doivent rester inaccessibles avant publication.
4. Rejouer avec le deuxième auteur à 6,3702 N et 2,4200 E. La recherche retourne le premier lieu à 0,02 km. Confirmer explicitement qu’il s’agit d’une autre mosquée au dépôt et à la correction. Vérifier [la publication du deuxième lieu](recette/m05/m5d-published.png).
5. Après publication, traiter la file isolée avec `php artisan queue:work database --stop-when-empty --tries=1`. Vérifier que les deux alertes vont au modérateur, que les deux décisions vont à l’auteur et que le premier motif est encore exact. Les quatre messages du deuxième cycle ont été contrôlés en HTML et texte brut après correction de la présentation.
6. Déposer via l’API un homonyme du premier lieu dans la même ville, à une autre adresse. La publication renvoie 409 et laisse le dépôt en attente. Un refus sans motif renvoie 422. Un refus motivé déclenche le courriel au témoin et ferme la possibilité de renvoi (409). Aucun travail en échec ni en attente à la fin.

**Portée des preuves.** Le simulateur iPhone 17 Pro Max sous iOS 26 a utilisé le formulaire Flutter instrumenté et l’API HTTP réelle. Les actions étaient pilotées par le test, les coordonnées et les deux WebP injectés. Les décisions ont été prises par API. La file de notifications et le transport SMTP vers la boîte locale ont réellement fonctionné. Les processus et données temporaires ont été supprimés. Le test Flutter de correction couvre aussi le double appui, une interruption réseau simulée et la reprise de la saisie. Un premier dépôt dont la réponse se perd nécessite de consulter le suivi avant de recommencer.

### Conditions de clôture

Le porteur et le testeur terrain doivent reprendre les vérifications physiques T06 sur iOS et Android à Cotonou, contrôler la position devant une entrée connue, vérifier la réception externe sur une boîte autorisée et consigner leur décision. Deux lieux légitimes portant exactement le même nom dans la même ville restent bloqués par la contrainte actuelle. La règle de distinction doit être décidée avant de la modifier.

## T07 · Homonymes et doublons M05-E · 9 décembre 2026

La recette remplace le résultat du contrôle d’homonyme de M05-D. Deux noms identiques dans la même ville demandent désormais un arbitrage explicite. Les tests de MosqueMatchesTest couvrent la proximité seule, le nom normalisé, l’adresse, les archives, les frontières, l’absence d’adresse, le refus motivé et les confirmations incomplètes ou périmées. Le test mobile de directory_test.dart vérifie deux résultats de même nom sur deux pages et ouvre la seconde adresse par son identifiant. Les tests d’import contrôlent la conservation des fiches antérieures et des archives.

Sur une instance PostgreSQL 14 isolée, deux processus ont tenté de publier simultanément deux propositions de même nom à environ onze mètres. Le premier a publié, le second a reçu 409. Après confirmation de la fiche distincte, les deux lieux ont coexisté. Le retour arrière a refusé de rétablir l’unicité et les deux lignes ont été conservées. Sur copie SQLite du pilote, migration, retour arrière, réapplication et nouvel amorçage ont conservé les trois lieux. Les essais n’utilisent aucune donnée terrain vérifiée.

## T08 · Signalements M06-A · 9 décembre 2026

Sur un iPhone 17 Pro Max simulé, le parcours instrumenté utilise Laravel en HTTP sur une base SQLite temporaire. Deux illustrations de recette sont déposées comme photos et publiées via le processus de contribution. Aucune donnée du pilote ne sert de cible.

1. Afficher la [deuxième image](recette/m06/m6a-gallery.png), toucher le drapeau puis ouvrir le [panneau des motifs](recette/m06/m6a-sheet.png). Choisir Mauvais lieu et envoyer le [formulaire photo](recette/m06/m6a-photo.png). La ligne en attente référence la photo 2 et le motif incorrect_information.
2. Depuis la même mosquée, soumettre le [formulaire de fiche](recette/m06/m6a-place.png) pour position incorrecte. La seconde ligne est en attente, photo_id est nul et le motif vaut wrong_location.
3. Les tests Flutter exercent aussi la vue agrandie, le double appui, la reprise après coupure, l’annulation du panneau, le refus de doublon, le retrait et le quota. Les tests Laravel couvrent les six motifs, les limites de longueur, les comptes distincts, les photos étrangères ou privées, le quota et la nouvelle soumission après décision.
4. La migration a été annulée et réappliquée sans cible photo sur SQLite et PostgreSQL. Après les deux dépôts de recette, le retour arrière sur la base isolée a été refusé et les deux lignes préservées.

Le transport externe de courriels reste désactivé pendant cette recette. Les notifications sont vérifiées par tests. La vérification intégrée du suivi et de la décision relève de M06-C.

## T08 · Suivi personnel M06-B · 9 décembre 2026

Sur iPhone 17 Pro Max simulé sous iOS 26.0, trois dépôts sur une base isolée ont été suivis de deux décisions par un autre compte via l’API. L’ouverture depuis le profil montre [les trois états](recette/m06/m6b-list.png) et [la réponse dépliée](recette/m06/m6b-reply.png). La photo de test utilisait des métadonnées sans téléchargement du média.

La file a traité cinq tâches sans échec. Le serveur SMTP local a reçu trois alertes de modération et deux décisions pour l’auteur attendu. Les versions texte et HTML des décisions ne contiennent ni note interne, ni précisions, ni réponse. La réception externe reste à vérifier.

Les tests automatisés couvrent notamment l’isolation des comptes, le curseur, le retrait de contenu, l’annulation de transaction, le double traitement, la reprise après erreur, la session expirée et le changement de compte pendant une requête. Le rendu compact est testé en 320 × 640 avec texte agrandi à 150 %.

## T08 · Recette intégrée M06-C · 9 décembre 2026

Le test permanent `ReportLifecycleTest` utilise deux jetons Sanctum et le transport de courriel en mémoire. Le lancer dans backend avec `php artisan test --filter ReportLifecycleTest` sur une base de test isolée.

1. Un contributeur dépose le même motif sur une fiche et sa photo. Les deux demandes apparaissent séparément. La répétition de la première renvoie 409. Le contributeur reçoit 403 sur la file et la décision.
2. Un modérateur voit deux dossiers dans la file et aucun dans son historique. Une décision sans justification échoue. La fiche est résolue avec réponse et la photo classée sans suite. Une deuxième décision sur la fiche renvoie 409. La file est vide.
3. L’auteur retrouve les décisions sans note interne. Son jeton révoqué ne permet plus ni lecture ni dépôt. Les quatre messages attendus sont adressés aux bons comptes. Les versions HTML et texte excluent les précisions, la note et la réponse.
4. Les identifiants invalides donnent 404 sur les deux routes. Avant correction, PostgreSQL renvoyait 500 pour 1.0. Le test Flutter de dépôt vérifie aussi la conservation du brouillon si le reçu est incomplet ou désigne une autre cible.

Un essai HTTP ponctuel entre MosqueApi et Laravel sur PostgreSQL isolé a confirmé les deux dépôts, les décisions par API, la lecture de la réponse accentuée et la séparation des historiques. La photo était représentée par ses métadonnées. Les tests de widgets couvrent la galerie, la panne réseau, la relance, le double appui, le quota et la session expirée. Le parcours visuel documenté en M06-A et B reste distinct de cet essai HTTP.

La réception sur une boîte externe et la recette sur appareil physique restent ouvertes. Le portail de modération relève de M07.

## T09 · Accès web M07-A · 9 décembre 2026

Ouvrir `/moderation` dans une fenêtre privée. Le visiteur doit arriver sur [la connexion](recette/m07/login1366.png). Un compte contributeur et un mauvais mot de passe obtiennent le même refus. Un modérateur ou administrateur voit [son espace](recette/m07/home1366.png) avec son rôle. Vérifier aussi [la connexion mobile](recette/m07/login360.png) et [la session mobile](recette/m07/home360.png).

Sur une base SQLite isolée avec compte fictif, Chrome a validé aux largeurs 360, 768 et 1 366 pixels la saisie, l’affichage du mot de passe, le rôle, l’absence de débordement horizontal et la déconnexion. La requête API avec le seul cookie web retourne 401. Une déconnexion sans preuve CSRF retourne 419. Après déconnexion valide, rejouer l’ancien cookie redirige vers la connexion.

Dans backend, lancer `php artisan test --filter ModerationSessionTest` sur une base de test dédiée. La suite couvre aussi le refus du jeton mobile sur le web, le changement de mot de passe, la perte de rôle, l’échappement du nom et la limitation des essais. Les décisions métier feront l’objet de tests séparés.

## T09 · Tableau de bord M07-B · 9 décembre 2026

Recette Chrome à 320, 375, 768, 1 024 et 1 440 pixels sur une base SQLite isolée. Les [captures ordinateur](recette/m07/dashboard.png) et [mobile](recette/m07/dashboard-mobile.png) utilisent des données fictives. Les 32 mosquées visibles, 13 propositions et 6 signalements en attente donnent 19 dossiers à traiter. Contrôles effectués sur la navigation, les cinq dossiers les plus anciens, la table des sept jours, les largeurs, l’actualisation et la déconnexion.

L’indisponibilité temporaire de la table de signalements a produit une page 503. Après rétablissement et simulation d’une file vide sans dépôt récent, Actualiser a réaffiché les indicateurs et les deux messages d’absence de données.

Depuis backend, lancer `php artisan test --filter ModerationDashboardTest` sur une base de test isolée. La suite couvre les bornes du calendrier local, les corrections successives, les publications retirées, les données confidentielles, les limites des listes et l’erreur de lecture.

## T09 · Propositions M07-C · 9 décembre 2026

Dans backend, lancer `php artisan test --filter ModerationProposalTest` sur une base dédiée. Les sept scénarios couvrent les permissions, les photos, les filtres, la pagination, les comparaisons, les motifs obligatoires, la reprise après correction, la version périmée, le fichier manquant et la protection CSRF.

Sur PostgreSQL isolé, Chrome a ouvert la [file](recette/m07/proposals.png) et la [fiche](recette/m07/proposal.png) aux largeurs 320, 375, 768, 920 et 1 440 pixels avec des données fictives. Aucun appel cartographique avant activation. La [carte](recette/m07/location.png) a chargé ses tuiles et son repère. La [confirmation](recette/m07/confirmation.png) a été annulée au clavier puis validée. Publication, correction, consultation après renvoi et refus vérifiés.

Deux comptes sur deux processus PHP ont présenté simultanément une publication et un refus pour le même dossier. Une réponse 302, une 409 et une seule notification supplémentaire. Le worker a traité sept notifications de décision et deux alertes de renvoi sans échec avec le transport en mémoire. Réception externe non testée.

## T09 · Signalements M07-D · 9 décembre 2026

Les [dossiers](recette/m07/reports.png), la [fiche de traitement](recette/m07/report.png), la [vue mobile](recette/m07/report-mobile.png) et la [confirmation](recette/m07/report-confirm.png) utilisent des données fictives. Chrome a contrôlé les largeurs 320, 375, 768, 920, 1 081 et 1 440 pixels sur PostgreSQL isolé. La recette couvre le filtre photo, l’annulation au clavier, le retrait de la sélection en passant au classement sans suite, le retrait ciblé, le retrait complet et une décision sans retrait.

Deux sessions web sur deux processus PHP ont envoyé en parallèle des décisions contradictoires sur le quatrième dossier. Le classement a abouti, le retrait a renvoyé 409 et la fiche est restée publique. Le worker a traité quatre notifications sans échec via le transport en mémoire. La réception externe reste à vérifier.

Un essai HTTP ponctuel avec le client Flutter a relu les quatre décisions et la réponse sans la justification interne. La galerie de la première fiche contient uniquement la deuxième photo, toujours servie en JPEG. Le premier fichier et la deuxième fiche retournent 404. Les autres fiches restent accessibles.

Dans backend, exécuter `php artisan test --filter ModerationReportTest` sur une base dédiée. La suite couvre également la pagination, les accès non autorisés, la protection CSRF, les cibles falsifiées, les retraits devenus impossibles et la confidentialité des données.

## T09 · Journal M07-E · 9 décembre 2026

Sur une base PostgreSQL dédiée, la migration a repris sept événements fictifs comprenant deux demandes de correction, deux renvois, une publication et deux retraits dont un lié à un signalement. La revue dans Chrome couvre les largeurs 320, 375, 768, 820, 1 081 et 1 440 pixels. Contrôles effectués sur le [journal](recette/m07/journal.png), la [chronologie](recette/m07/timeline.png), le [rendu mobile](recette/m07/timeline-mobile.png), le cumul des filtres et la navigation entre signalement et fiche. Une nouvelle décision web a ajouté une huitième entrée. La justification et la réponse apparaissent dans le détail réservé.

Depuis backend, lancer `php artisan test --filter ModerationJournalTest` sur une base de test dédiée. Vérifier les bornes de minuit, les accès refusés, le traitement API, la conservation des versions, le rejet des mutations SQL, la reprise des données et l’annulation de la décision si le journal ne peut pas être écrit. La suite complète est passée deux fois de suite sur la même base de test PostgreSQL après correction de la recréation de la fonction de protection.

## T09 · Recette intégrée M07-F · 9 décembre 2026

Sur une instance Laravel isolée avec PostgreSQL, trois comptes fictifs ont joué les rôles de contributeur, de modérateur et d’auteur des signalements. Le client HTTP Flutter a communiqué avec la même instance que Chrome. Ce scénario ponctuel complète les tests permanents de droits, de confidentialité, de pagination et de validation des identifiants dans [ModerationAcceptanceTest](../backend/tests/Feature/ModerationAcceptanceTest.php).

1. Déposer une proposition avec deux photos. Depuis le tableau de bord web, ouvrir la file, vérifier les deux images et demander une précision sur le portail.
2. Relire la demande dans le suivi Flutter, préciser l’entrée et soumettre la révision 2. Vérifier le texte et les photos dans Chrome puis publier.
3. Signaler la seconde photo, traiter le signalement avec retrait et vérifier que la première reste disponible. Signaler ensuite la fiche, la retirer et vérifier que les contenus retirés ne sont plus accessibles publiquement.
4. Relire les décisions côté client et vérifier les droits sur les réponses. Contrôler les compteurs revenus à zéro, les cinq événements du journal et les chronologies. Se déconnecter et vérifier la redirection vers la connexion.

Le scénario a réussi. La [capture du journal](recette/m07/m07f-history.png) montre la séparation entre justification interne et réponse privée. Les libellés en majuscules sont des marqueurs fictifs utilisés pour détecter les fuites.

Le worker a remis huit courriels au collecteur SMTP local sans échec. Quatre alertes sont destinées au modérateur, deux décisions au contributeur et deux avis à l’auteur des signalements. Les parties texte et HTML contiennent les notes attendues pour le contributeur et excluent les marqueurs privés des signalements. La livraison externe, les pannes et la reprise restent à qualifier en T10.

Les 92 tests Laravel et 930 assertions passent sur chacun des moteurs SQLite et PostgreSQL. Les 75 tests Flutter, l’analyse Dart, le formatage, Pint et la validation Composer passent également. Le parcours intégré utilise le client Flutter en test, sans manipulation sur téléphone physique.

## T10 · Notifications M08-A · 9 décembre 2026

| Événement | Destinataire | Contenu attendu |
|---|---|---|
| Dépôt ou correction | Chaque modérateur et administrateur encore habilité | Type, numéro et révision de la proposition |
| Signalement de fiche ou de photo | Même équipe, un envoi individuel par compte | Type de cible et numéro du signalement |
| Publication, correction demandée, refus ou archivage | Auteur de la proposition | Lieu, décision et éventuelle note destinée à l’auteur |
| Résolution ou classement sans suite | Auteur du signalement | Numéro et décision. La réponse privée reste dans l’application |
| Récupération du compte | Titulaire du compte | Code encore valide, durée et consigne de sécurité |

La recette ponctuelle a utilisé une base SQLite séparée, deux workers Laravel, un cache partagé en base et un collecteur SMTP sans relais. Elle a injecté les notifications en file pour isoler le transport. Les tests métier et la recette M07-F couvrent les déclencheurs.

Sur 31 tâches, le collecteur a reçu les 15 messages attendus. Les quatre alertes ont atteint chacun des deux membres habilités. Le contributeur a reçu quatre décisions et un seul code valide. Deux décisions ont atteint l’auteur des signalements. Les onze doublons, quatre alertes destinées à un compte rétrogradé avant traitement et un code remplacé ont été écartés. Aucun échec enregistré. Les deux parties MIME et les destinataires ont été contrôlés. [Aperçu du message de correction dans Chrome à 350 px](recette/m08/correction.png).

Pour rejouer les contrôles automatisés depuis backend, lancer `php artisan test --compact --filter='NotificationDeliveryTest|ContributionMailTest|ReportLifecycleTest|AccountTest'`. Ces tests utilisent un transport en mémoire ou des notifications simulées. Ils ne nécessitent aucun accès SMTP externe.

### Conditions d’exploitation

Les workers doivent partager le cache et la clé de chiffrement Laravel. Redémarrer les workers après mise à jour. Chaque avis est identifié par sa famille, son événement et le compte destinataire. Un verrou de 120 secondes écarte les traitements simultanés. Après acceptation du message par le transport, une empreinte est conservée sept jours. Une nouvelle révision possède sa propre clé.

Un cache vidé, une reprise tardive ou une interruption entre acceptation SMTP et écriture de l’empreinte peuvent permettre un nouvel envoi. La reprise et le suivi des pannes relèvent de M08-B. Le test local ne démontre ni la livraison en boîte externe ni le rendu dans tous les clients de messagerie.

## T10 · Pannes et reprise M08-B · 10 décembre 2026

Recette avec un worker Laravel database, un relais SMTP sans transfert et des comptes fictifs sur une base dédiée. Les échéances enregistrées de 30, 120 et 600 secondes ont été lues en base puis avancées pour accélérer la recette.

| Incident provoqué | Résultat observé |
|---|---|
| Relais arrêté | Trois reprises différées puis échec visible après la quatrième tentative. Après rétablissement, le retry ciblé produit un seul message. |
| Refus SMTP 451 | Remise différée puis succès après rétablissement. |
| Refus SMTP 550 | Échec immédiat. Une reprise ciblée après correction produit un message. |
| Arrêt forcé du worker après réception du message et avant réponse SMTP | Après expiration simulée du verrou et de la réservation, l’empreinte et l’UUID apparaissent dans le contrôle. Une tentative de reprise avant rapprochement reste bloquée. Le Message-ID est retrouvé dans le collecteur. Après confirmation et rejeu, aucun deuxième message. |

Quatre messages reçus au total, quatre Message-ID distincts. Au terme de la recette, la file, les échecs et les remises incertaines sont vides. Les tests permanents couvrent également le refus de rapprochement prématuré, la confirmation d’un refus, le filtrage des travaux sans rapport et un retard de worker. Voir le [mode opératoire](PILOT_COTONOU_RUNBOOK.md#exploiter-la-file-de-courriels). La délivrabilité externe et les alarmes d’infrastructure de l’hébergeur restent à vérifier lors de la mise en service.

## T11 · Administration des accès M09-A · 10 décembre 2026

Un administrateur ouvre **Gestion des accès** dans le portail, recherche un compte par nom ou adresse, sélectionne son nouveau rôle et indique le motif. L’historique du compte affiche la date en heure du Bénin, l’auteur, la transition et le motif. L’administrateur consulte ses propres droits en lecture seule. Le serveur vérifie de nouveau les droits de l’auteur et le rôle attendu du compte sous verrou. L’écriture du rôle et son inscription dans l’historique forment une transaction.

Deux sessions Chrome distinctes ont servi à vérifier l’effet sur une session déjà ouverte. Le modérateur reçoit 403 en accès direct, obtient l’accès après promotion, puis reçoit à nouveau 403 après rétrogradation. Le retrait du dernier droit de modération le renvoie vers la connexion. La recherche, la confirmation, l’historique et le formulaire ont été exercés sur une base isolée, sur ordinateur et à 390 pixels de largeur. [Capture du compte de recette](recette/m09/acces-compte.png).

Les tests Laravel couvrent le visiteur, le contributeur, le modérateur et l’administrateur, la modification de son propre compte, un motif absent, un rôle inconnu et un formulaire devenu obsolète. Le retrait territorial relève de la prochaine étape.

## T11 · Territoires de modération M09-B · 10 décembre 2026

En recette isolée, créer des lieux, propositions et signalements à Cotonou et à Ouidah. Ouvrir deux sessions Chrome, une comme administrateur, l’autre comme modérateur de Cotonou. Créer Ouidah dans le portail, transférer le compte puis actualiser la session du modérateur. Les dossiers de Cotonou disparaissent, une URL directe de Cotonou renvoie 404 et les signalements de Ouidah deviennent visibles. Retirer le territoire et vérifier que la file devient vide. La page des territoires a aussi été vérifiée à 390 pixels. [Capture du portail sur données fictives](recette/m09/territoires.png).

Avant le transfert, deux signalements ont produit trois tâches en file. Après retrait, un worker Laravel les a traitées sur un transport en mémoire. Seuls les deux avis à l’administrateur ont été remis. Les tests permanents couvrent également le tableau de bord, les photos privées, les files API, les décisions, le retrait, le journal, les doublons de territoire, la perte du rôle et les formulaires obsolètes. Le retour arrière et la réapplication de la migration ont été exercés sur SQLite isolé.

## Contribution mondiale et découverte automatique · 10 décembre 2026

Sur un iPhone 17 Pro Max simulé à Dakar (14.6928, -17.4467), un contributeur a placé et confirmé le repère, renseigné Dakar et Sénégal, puis envoyé le formulaire. La base de recette ne comportait ni fiche ni modérateur local. La recherche publique est restée vide avant la décision. Après publication depuis le portail par un administrateur, le client a retrouvé le point, la ville et le pays attendus. À la réouverture, les résultats de proximité sont apparus automatiquement. Le marqueur sur la carte a ouvert la fiche.

Pour reproduire la recette, utiliser une instance Laravel locale jetable avec un contributeur, un administrateur et un annuaire vide. Simuler le GPS à Dakar, autoriser la localisation pendant l’utilisation et activer le mode de proximité. Depuis frontend, exécuter le test ci-dessous avec les identifiants de la base de recette. Dans le portail web de cette instance, publier la proposition après constat de son absence dans la recherche publique. Le test attend la publication pendant deux minutes.

    flutter test integration_test/worldwide_contribution_test.dart -d "$SIMULATOR_ID" \
      --dart-define=SAJDAWAY_API_URL=http://127.0.0.1:18791/api/v1 \
      --dart-define=QA_CONTRIBUTOR="$QA_CONTRIBUTOR" --dart-define=QA_PASSWORD="$QA_PASSWORD"

Le rayon initial est de 5 km. Le client envoie le centre et le rayon sans filtre de ville. Une mesure GPS de plus de deux minutes est rejetée. La localisation automatique utilise une permission déjà accordée et se limite au premier plan. Le choix « Sans GPS » est mémorisé, une recherche manuelle de ville ou de zone a priorité sur les réponses GPS en cours. Les tests Flutter couvrent ces transitions. La ville et le pays suggérés par le géocodeur du téléphone restent modifiables. Le repère confirmé reste la référence en cas d’indisponibilité du géocodeur.

### T12 · Recette de lancement

Le [dossier de décision M10](recette/m10/DECISION_PILOTE.md) consigne les contrôles exécutés, la restauration isolée, les preuves terrain manquantes et les conditions de réouverture de la décision.
