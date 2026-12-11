# Itinéraire à pied dans SajdaWay

Depuis une fiche publiée, **Ouvrir l’itinéraire** affiche la carte. **Depuis ma position** utilise une mesure GPS récente. L’alternative **Choisir le départ sur la carte** fonctionne sans permission de localisation. Un appui sur **Calculer le trajet** lance le calcul pour le point choisi. Le zoom, le déplacement de la carte et la consultation de la fiche ne déclenchent aucun calcul. Le tracé reste en mémoire pendant la consultation.

Le point d’arrivée est l’entrée enregistrée dans la fiche publique. Le moteur raccorde les deux points au réseau piéton cartographié dans une limite de 100 mètres chacun. L’écran donne la distance et la durée du chemin calculé et précise l’écart restant entre sa fin et le repère. Un chemin absent donne un message et permet de changer de départ. Les options externes restent disponibles pour le guidage vocal.

## Exploitation et coût

Le pilote local utilise le moteur OSRM piéton de FOSSGIS, sans clé ni abonnement. Laravel régule les appels avec un verrou temporel partagé de deux secondes entre deux départs de requête et limite chaque client à dix appels par minute. Utiliser le cache Laravel partagé en exploitation. Aucun recalcul périodique, tentative automatique, service de localisation en arrière-plan ou historique des trajets n’est nécessaire. Le fournisseur peut enregistrer les coordonnées dans ses journaux. Conserver les coordonnées hors des journaux applicatifs et des outils de suivi HTTP en exploitation.

L’environnement de production requiert une configuration explicite de `WALKING_ROUTER_URL`, la racine HTTPS d’un service OSRM avec **profil piéton**. Le choix d’exploitation dépend du trafic mesuré, du coût de l’hébergement et des limites du fournisseur. Le proxy renvoie une indisponibilité si le service n’est pas configuré. La notice de confidentialité doit identifier le prestataire retenu. [Fonctionnement, attribution et limites du service pilote](https://routing.openstreetmap.de/about.html).

## Contrat Laravel

`POST /api/v1/mosques/{mosque}/walking-route` reçoit un JSON avec `latitude` et `longitude` pour le départ. L’API retrouve l’entrée à partir de la fiche publiée. La réponse 200 contient `coordinates` (liste de paires longitude, latitude), `meters`, `seconds` et `entrance_gap` en mètres. La réponse est privée et non stockable. Une fiche absente ou retirée renvoie 404, des coordonnées invalides ou une absence de chemin 422, une limite de trafic 429 et une panne du moteur 503.

## Rejouer la recette

Le test Flutter `frontend/integration_test/walking_route_test.dart` ouvre une fiche depuis Laravel, demande le trajet avec le GPS du simulateur, vérifie les deux extrémités de la polyligne et relève la distance et la durée affichées. Lancer les deux scénarios sur une base de recette séparée. La fiche 1 correspond à l’entrée de démonstration de Cotonou (6.3703, 2.3912), la fiche 4 à l’entrée fictive de Porto-Novo (6.4969, 2.6289). Utiliser respectivement les départs simulés (6.3710, 2.3900) et (6.4961, 2.6258). Fournir l’URL du backend local via `SAJDAWAY_API_URL` et l’identifiant via `WALK_FIXTURE_ID` aux tests sur appareil.

## Résultats sur iPhone 17 Pro Max simulé · 11 décembre 2026

| Ville | Distance et durée affichées | Points du tracé | Écart à l’entrée |
|---|---|---|---|
| Cotonou | 360 m · 5 min | 7 | 26 m |
| Porto-Novo | 1,05 km · 15 min | 14 | 31 m |

Les deux parcours sont passés depuis la fiche publiée de recette, avec le GPS simulé, Laravel local et le service piéton en ligne. Les deux extrémités de chaque tracé se trouvent à moins de 101 mètres des points attendus. Le contrôle physique du dernier tronçon jusqu’au portail reste à effectuer.

## Suivre la marche

Avec un départ GPS, SajdaWay suit la marche pendant la consultation de l’écran au premier plan. Le point bleu se déplace, la carte suit le marcheur et le panneau estime la distance et le temps restants à partir de sa position sur le tracé. Glisser la carte permet d’explorer le quartier ; le bouton de recentrage reprend le suivi de la position. Un départ choisi manuellement conserve le mode aperçu.

Les mises à jour sont calculées sur le téléphone. Une mesure ancienne est ignorée, une précision supérieure à 35 m suspend la progression et un écart de plus de 45 m au chemin affiche « Hors du tracé ». Le recalcul nécessite une action explicite. Une mesure précise à 15 m ou mieux, dans un rayon de 15 m de l’entrée, termine le suivi. Le bouton de pause, la fermeture de l’écran et le passage en arrière-plan interrompent l’écoute GPS.

Lors de la recette en mouvement du 11 décembre sur l’iPhone 17 Pro Max simulé à Cotonou, l’écran est passé de 360 m et 5 min à 151 m et 3 min. Le déplacement hors du chemin a déclenché l’état prévu ; le retour au repère a terminé la progression. Pour reproduire ce scénario, ajouter le paramètre de compilation `WALK_MOVEMENT=true` au test et injecter successivement le point imprimé sous `WALK_MOVE`, une position distante du trajet puis les coordonnées de l’entrée.

### Explorer la carte pendant le trajet

Le bouton plein écran agrandit la carte et conserve le cadrage. Utiliser un doigt pour déplacer la vue, deux doigts pour zoomer ou tourner, ou les commandes visibles pour régler le zoom, tourner de 45° et remettre le nord en haut. La vue d’ensemble cadre le trajet ; la cible revient au marcheur, au départ choisi ou à l’entrée selon les données disponibles. Le bouton de réduction ou le retour système quitte le plein écran. Ces actions agissent uniquement sur la carte et ne redemandent aucun trajet au serveur.
