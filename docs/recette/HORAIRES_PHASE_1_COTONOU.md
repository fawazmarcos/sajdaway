# Calendrier de contrôle de Cotonou · 17 décembre 2026

**Décision technique.** Retenir le calcul embarqué comme candidat pour le pilote. La vérification numérique est reproductible. L’adoption du réglage religieux pour Cotonou reste ouverte. Les sources consultées publient des calendriers pour la ville, mais leur usage par une mosquée de Cotonou ou leur approbation par une instance béninoise restent à établir.

## Réglage candidat BN-COT-1

Le calcul utilise le centre de Cotonou (6,37° N, 2,42° E), la date civile locale et le fuseau Africa/Porto-Novo (UTC+1 sur toutes les dates témoins). Le préréglage Ligue islamique mondiale utilise 18° pour Fajr et 17° pour Isha, Asr standard (facteur d’ombre 1), arrondi à la minute la plus proche et ajustement intégré de +1 minute pour Dhuhr. Le banc utilise adhan_dart 2.0.2 sous licence MIT, résolu et exécuté avec Dart 3.12.2, version compatible avec le projet Flutter. L’intégration mobile relève de la phase 2. [Bibliothèque et documentation](https://pub.dev/packages/adhan_dart/versions/2.0.2)

## Calendrier calculé et comparaison

Les heures suivantes sont les sorties locales du banc. Le dernier champ donne les écarts signés en minutes, calcul moins référence, dans l’ordre des six colonnes. La référence technique est AlAdhan, méthode 3, école 0, mêmes coordonnées et même fuseau. Les champs utilisés sont Fajr, Sunrise, Dhuhr, Asr, Maghrib et Isha. Les heures d’iqama, d’imsak et de rassemblement du vendredi ne servent pas au contrôle. [Exemple de requête datée](https://api.aladhan.com/v1/timings/21-06-2026?latitude=6.37&longitude=2.42&method=3&school=0&timezonestring=Africa%2FPorto-Novo)

| Date 2026 | Fajr | Chourouk | Dhuhr | Asr | Maghrib | Isha | Écarts |
|---|---|---|---|---|---|---|---|
| 20 mars | 05:45 | 06:55 | 12:59 | 16:09 | 19:01 | 20:06 | 0 / 0 / +1 / +1 / 0 / 0 |
| 21 juin | 05:21 | 06:37 | 12:53 | 16:20 | 19:07 | 20:19 | 0 / 0 / +1 / +1 / 0 / 0 |
| 22 septembre | 05:31 | 06:40 | 12:44 | 15:53 | 18:46 | 19:51 | 0 / 0 / +1 / −1 / 0 / 0 |
| 17 décembre | 05:39 | 06:54 | 12:47 | 16:08 | 18:39 | 19:50 | 0 / 0 / +1 / 0 / 0 / 0 |

Le décalage constant de Dhuhr correspond à l’ajustement du préréglage. La cause exacte des écarts d’une minute pour Asr reste ouverte. Minare publie le 17 décembre les mêmes six valeurs qu’AlAdhan. L’indépendance de leurs moteurs reste inconnue. [Calendrier mensuel de Minare](https://minare.app/fr/horaires-de-priere/benin/cotonou)

**Contre-épreuve.** Le 18 février, le calendrier de Ramadan publié par Sajda donne 05:50 pour Fajr et 20:32 pour Isha. Notre candidat calcule 05:56 et 20:09, soit +6 et −23 minutes. L’heure publiée pour Isha correspond ce jour-là à 90 minutes après Maghrib. La convention effectivement suivie sur place reste à confirmer. Une correction fixe de ces écarts appliquée à toute l’année serait injustifiée. [Calendrier Sajda pour Cotonou](https://sajda.com/fr/ramadan/benin/littoral-cotonou/2394819?method=341)

## Rejouer le contrôle

Depuis la racine du dépôt, exécuter les commandes suivantes. Le verrou de dépendances et les relevés datés sont versionnés. Après récupération de la dépendance, les calculs fonctionnent hors ligne.

```sh
cd scripts/prayer_reference
dart pub get --enforce-lockfile
dart analyze
dart run compare.dart
dart run compare.dart --compare-calendars
```

Le contrôle technique signale un échec au-delà de deux minutes sur une seule valeur de la série comparable. Ce seuil proposé sert à détecter une régression logicielle. La contre-épreuve affiche les écarts entre calendriers de conventions potentiellement différentes. Le banc a aussi produit les mêmes résultats avec les fuseaux système America/New_York et Africa/Porto-Novo.

## Conditions de clôture et politique mondiale proposée

- **Validation locale.** Obtenir un calendrier daté dont l’usage à Cotonou est attesté, identifier l’émetteur et confirmer que ses colonnes indiquent les heures d’entrée. Examiner avec lui les différences de Fajr, Asr et Isha, y compris pendant Ramadan. Enregistrer ensuite la décision de l’équipe sur les paramètres et la tolérance avant publication.
- **Versionnement.** Associer à chaque réglage son territoire, sa version, sa date d’effet et sa référence approuvée. Toute évolution doit repasser les dates témoins et documenter les différences.
- **Territoire sans méthode validée.** Proposer la méthode Ligue islamique mondiale comme convention de calcul explicitement nommée dans l’interface. L’équipe SajdaWay décide des dérogations documentées.
- **Hautes latitudes.** Lorsqu’un événement ne peut être déterminé selon la règle approuvée, afficher « Horaire indisponible » et exclure cette valeur de la prochaine prière. Toute estimation régionale requiert une règle documentée et un libellé explicite. Tester au solstice avant diffusion.

Après validation locale, la phase 2 livrera l’écran du jour selon la position autorisée ou la ville choisie.
