# Recette du pilote des horaires de prière

## Décision du 17 décembre 2026

**Maintenir le module en recette interne.** Le candidat BN-COT-1 utilise la Ligue islamique mondiale (Fajr 18°, Isha 17°), Asr standard et le fuseau du lieu. Les contrôles techniques portent sur le code issu de `ae0c350` et la correction de libellé polaire livrée avec ce rapport. L’adoption du réglage au Bénin et le parcours de permission sur un téléphone physique restent à valider pour ouvrir la diffusion.

## Comparaison des heures d’entrée au Bénin

Le tableau donne les écarts en minutes entre le calcul de l’application et AlAdhan à paramètres identiques, dans l’ordre **Fajr / Chourouk / Dhuhr / Asr / Maghrib / Isha**. Pour Porto-Novo, les six heures calculées figurent également dans le tableau. Les coordonnées du contrôle sont 6,37° N et 2,42° E pour Cotonou, 6,49646° N et 2,60359° E pour Porto-Novo. Les quatre dates utilisent Africa/Porto-Novo. [Banc et relevés de Cotonou](HORAIRES_PHASE_1_COTONOU.md) · [Requête datée pour Porto-Novo](https://api.aladhan.com/v1/timings/17-12-2026?latitude=6.49646&longitude=2.60359&method=3&school=0&timezonestring=Africa%2FPorto-Novo)

| Date en 2026 | Écarts Cotonou | Heures calculées à Porto-Novo | Écarts Porto-Novo |
|---|---|---|---|
| 20 mars | 0 / 0 / +1 / +1 / 0 / 0 | 05:45 / 06:54 / 12:58 / 16:08 / 19:00 / 20:05 | 0 / 0 / +1 / 0 / 0 / 0 |
| 21 juin | 0 / 0 / +1 / +1 / 0 / 0 | 05:20 / 06:36 / 12:52 / 16:19 / 19:06 / 20:18 | 0 / 0 / +1 / 0 / 0 / 0 |
| 22 septembre | 0 / 0 / +1 / −1 / 0 / 0 | 05:30 / 06:39 / 12:43 / 15:53 / 18:46 / 19:51 | 0 / 0 / +1 / −1 / 0 / 0 |
| 17 décembre | 0 / 0 / +1 / 0 / 0 / 0 | 05:38 / 06:53 / 12:47 / 16:07 / 18:38 / 19:49 | 0 / 0 / +1 / 0 / 0 / 0 |

Les 48 comparaisons respectent le seuil technique de deux minutes. Dhuhr inclut une minute d’ajustement dans le préréglage. L’origine exacte de l’écart observé sur certaines valeurs d’Asr reste à confirmer. La contre-épreuve du 18 février à Cotonou donne toujours, face au calendrier de Ramadan publié par Sajda, **+6 minutes à Fajr et −23 minutes à Isha**. Les comparateurs en ligne documentent des conventions de calcul. La recherche de cette phase n’a pas permis d’attester le calendrier effectivement utilisé dans une mosquée de chacune des deux villes. [Calendrier Sajda](https://sajda.com/fr/ramadan/benin/littoral-cotonou/2394819?method=341)

## Parcours reproduits

| Situation | Résultat et niveau de vérification |
|---|---|
| Voyage à New York | Tests de calcul du 8 mars et du 1er novembre 2026, avec passage entre UTC−5 et UTC−4. À 02 h UTC le 8 mars, la date affichée est encore le 7 mars à New York. Le parcours mobile choisit New York dans le catalogue, retrouve America/New_York et conserve le même horaire au retour sur l’accueil. |
| Annuaire vide | Le test d’intégration ouvre l’accueil avec zéro mosquée et un point injecté à Cotonou. Le détail contient Chourouk et le bandeau reprend la même prochaine prière. |
| Position refusée | Le test de widget vérifie que l’écran sans lieu ouvre le parcours manuel, qu’un refus simulé affiche un message et que « Choisir une ville » reste accessible. |
| Minuit et reprise | L’horloge de test passe de « Fajr demain » à « Fajr » à minuit local. Un second test suspend l’application le 17 décembre au soir et la reprend le 18 à 12 h UTC. Le bandeau affiche Asr sans attendre le minuteur de la veille. |
| Soleil de minuit et nuit polaire | À Tromsø à 18 h UTC le 21 juin et le 21 décembre, Chourouk est indisponible. Le prochain horaire calculable est Dhuhr du lendemain, respectivement à 12:47 et 11:44. Le bandeau et le détail l’identifient désormais comme « Prochain horaire disponible ». |
| Accessibilité | Le test de bandeau passe sur 320 pixels logiques avec texte à 200 %. Une écoute de la prononciation de Chourouk avec lecteur d’écran reste à faire sur téléphone. |

## Vérification sur mobile

L’analyse statique Flutter et les 107 tests unitaires et de widgets passent. Le parcours d’intégration de Cotonou à New York passe sur le simulateur iPhone 17 Pro Max (iOS 26.0) et sur un émulateur Android 15 (API 35). Sur Android, le mode avion était activé et le système confirmait l’absence de réseau actif. Le test utilise le catalogue et le calcul embarqués, avec position initiale, annuaire vide et stockage de session simulés.

## Vérifications terrain avant diffusion

1. Obtenir, pour Cotonou et Porto-Novo, une photo ou un document daté dont l’émetteur et l’usage local sont identifiables. Confirmer que les colonnes donnent les heures d’entrée. Reprendre la comparaison, notamment pendant Ramadan, puis consigner la décision de l’équipe sur Fajr, Asr et Isha.
2. Sur un téléphone de test, ouvrir l’accueil avec permission indéterminée, la refuser, sélectionner une ville, puis accorder la permission et vérifier le point réel. Couper le réseau, rouvrir les horaires, tester la reprise et écouter les libellés avec le lecteur d’écran. Consigner le modèle, la version système et les résultats.

## Complément du 17 décembre · notifications simples

Sur l’émulateur Android 15 (API 35), la recette a activé Dhuhr avec un lieu de test choisi pour obtenir un horaire imminent. Le moteur de SajdaWay a programmé la notification pour 16 h 41 UTC. À 16 h 41 min 08 s UTC, le système exposait le titre « C’est l’heure de Dhuhr », l’écran était éteint et le verrouillage par code actif. Le test a ensuite identifié la notification livrée par son identifiant et annulé les rappels de recette.

Sur l’iPhone 15 Pro Max physique, la version de recette autonome a été installée et lancée. Le testeur a confirmé la réception de la notification « Tester un rappel » sur écran verrouillé. Cette observation porte sur le rappel de test à 30 secondes. L’annuaire distant ne fait pas partie de ce montage de recette. Les horaires et la programmation des rappels sont calculés localement.

Le parcours Android a également activé Fajr et Isha à Cotonou, ouvert les horaires de New York puis comparé les identifiants et les échéances conservés par le système. La liste était identique. Après désactivation de Fajr, seuls les rappels d’Isha restaient programmés.
