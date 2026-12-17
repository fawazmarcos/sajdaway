# Horaires de prière et Chourouk dans SajdaWay

**Statut du module** · Phase 1 en cours. Le [calendrier de contrôle et les écarts observés](recette/HORAIRES_PHASE_1_COTONOU.md) sont disponibles. La validation de la référence locale reste ouverte. L’écran du jour et le bandeau de prochaine prière sont disponibles en recette avec le réglage provisoire. La [recette de phase 4](recette/HORAIRES_PHASE_4.md) consigne les vérifications techniques. La décision de diffusion attend les calendriers locaux et la recette sur téléphone physique.

## Ce que l’utilisateur doit pouvoir faire

Une personne qui arrive à Porto-Novo doit pouvoir ouvrir SajdaWay, connaître l’heure d’entrée de la prochaine prière et trouver une mosquée à proximité. Si aucune mosquée n’a encore été référencée dans sa zone, les horaires restent utiles. Une personne qui prépare un voyage peut aussi consulter les horaires de sa destination en choisissant une ville.

SajdaWay assume la responsabilité du calcul. L’équipe définit la méthode applicable, les règles de calcul d’Asr et les éventuelles adaptations régionales. L’utilisateur choisit son lieu de référence. Les paramètres religieux et les heures affichées relèvent exclusivement de l’équipe SajdaWay.

L’écran du jour présente, dans l’ordre, **Fajr**, **Chourouk · Lever du soleil**, **Dhuhr**, **Asr**, **Maghrib** et **Isha**. Le Chourouk constitue un repère solaire. Seules les cinq prières peuvent figurer sous le libellé « Prochaine prière ». Le vendredi, l’horaire calculé de la mi-journée porte le nom **Dhuhr**. Sur une fiche de mosquée, la communauté peut toujours indiquer si la Joumou’a y est célébrée, selon le circuit de modération existant. L’heure du rassemblement reste hors du périmètre de ce module.

## Phase 1 — Valider les règles de calcul sur des dates de référence

**Livrable attendu.** Un calendrier de contrôle pour Cotonou, reproductible et approuvé par l’équipe, avant toute intégration à l’accueil.

Recueillir un calendrier local identifié et daté pour plusieurs périodes de l’année. Documenter sa provenance, son fuseau et la signification des heures publiées afin de comparer des heures d’entrée en prière. Examiner notamment Fajr et Isha, la règle d’Asr et l’arrondi à la minute. Consigner les écarts observés et faire approuver la tolérance ainsi que le réglage retenu. Une concordance sur une seule journée ne suffit pas à choisir la méthode du pilote.

Évaluer le calcul local en Dart avec [adhan_dart](https://pub.dev/packages/adhan_dart). Ce choix vise un usage hors ligne et évite une requête payante ou un transfert de position à chaque consultation. Vérifier la compatibilité Flutter, la licence et les résultats sur les dates témoins. Définir comment l’équipe versionnera les règles, quelle méthode s’appliquera lorsqu’un pays n’a pas de réglage validé et comment présenter une heure indéterminable aux hautes latitudes.

**Critère de fin.** Une seconde personne peut reproduire les horaires de référence. La méthode, les écarts admis, le traitement des cas indéterminables et la décision de l’équipe sont consignés. Tout écart inexpliqué reste ouvert.

## Phase 2 — Livrer les horaires du jour pour le lieu choisi

**Livrable attendu.** Un premier écran « Horaires de prière » accessible sur mobile, fonctionnel pour une position autorisée ou une ville choisie.

Réutiliser le choix de lieu de l’accueil. En mode « Autour de moi », reprendre la position obtenue avec l’accord de l’utilisateur. En recherche manuelle, utiliser la ville sélectionnée. Aujourd’hui, le sélecteur renvoie un nom et un pays et s’appuie sur les villes de l’annuaire. Pour les horaires, résoudre des coordonnées de référence et un fuseau IANA pour la ville, y compris lorsqu’elle ne contient aucune mosquée publiée. Traiter les villes homonymes en présentant leur région et leur pays. Pour un premier lancement sans lieu connu, proposer de choisir une ville ou d’utiliser sa position.

Calculer les heures pour la **date civile du lieu consulté**. Afficher la ville, la date et la méthode appliquée. Une fois le lieu et son fuseau connus, permettre la consultation hors ligne. En cas de GPS indisponible, identifier explicitement un éventuel dernier lieu connu et permettre d’en choisir un autre. Une réponse GPS tardive doit respecter tout choix manuel intervenu entre-temps.

**Critère de fin.** Depuis un téléphone réglé sur Cotonou, sélectionner New York affiche la journée de New York à son heure locale. Couper le réseau après résolution du lieu permet encore de consulter ses horaires. Refuser la localisation laisse le parcours par ville accessible.

**Recette de la version pilote.** Depuis l’accueil, toucher le bandeau des horaires sous la recherche. Contrôler la ville active ou la position, puis ouvrir « Choisir une ville » et rechercher New York City. Le catalogue GeoNames embarqué couvre 34 295 localités et affiche la région et le pays. Il fonctionne indépendamment de la couverture de l’annuaire des mosquées. Pour une localité absente, le GPS permet un calcul au point exact. Une ville sélectionnée est conservée sur le téléphone et peut être retrouvée à la prochaine consultation sans zone active sur l’accueil. Le fuseau est résolu sur l’appareil. Les cas polaires sans lever ou coucher exploitable affichent Dhuhr et signalent les autres heures indisponibles par prudence pendant le pilote.

**Contrôles réalisés le 17 décembre 2026.** Les 102 tests Flutter passent. Le test d’intégration sur iPhone 17 Pro Max a ouvert l’écran depuis l’accueil avec une position injectée à Cotonou, choisi New York City dans le catalogue embarqué et vérifié le fuseau America/New_York. Les tests de calcul couvrent aussi les deux transitions horaires américaines, la ligne de changement de date et le soleil de minuit. La confirmation des paramètres par une référence locale et la recette sur appareil physique restent ouvertes.

## Phase 3 — Intégrer la prochaine prière à l’accueil

**Livrable attendu.** Une ligne compacte indique la prochaine prière, son heure et le lieu. Un appui ouvre les horaires du jour. La recherche de mosquées reste immédiatement accessible.

Partager le même calcul entre l’accueil et l’écran détaillé. Actualiser au passage d’un horaire, à minuit dans le lieu consulté, au retour dans l’application et au changement de lieu. Après Fajr, la prochaine prière est Dhuhr, même si le Chourouk est encore à venir. Après Isha, afficher le Fajr du lendemain avec la mention « demain ».

Prévoir un chargement discret lors du premier calcul. Lors d’une actualisation du même lieu, garder les horaires valides à l’écran. Lors d’un changement de ville, associer le nom et les heures à la même réponse afin d’éviter d’afficher brièvement les heures de l’ancienne ville sous le nouveau nom.

**Critère de fin.** Une horloge de test permet de franchir Fajr, le Chourouk, Isha et minuit sans rouvrir l’écran. L’accueil et le détail affichent toujours la même prochaine prière. Vérifier aussi le vendredi, les petits écrans, le texte agrandi et la lecture vocale du Chourouk.

**Recette de phase 3.** Le bandeau sous la recherche indique le lieu utilisé et ouvre les horaires du jour. Les deux écrans recalculent au prochain horaire, à minuit local et à la reprise. Le contrôle sur iPhone 17 Pro Max a vérifié que l’horaire de Cotonou est identique sur les deux écrans et que le choix de New York se retrouve au retour sur l’accueil. Les tests à horloge simulée couvrent le passage exact de Fajr à Dhuhr, le maintien de Dhuhr au Chourouk, le Fajr de demain après Isha et le retrait de « demain » à minuit. Le contrôle de petit écran utilise une largeur de 320 et un texte agrandi à 200 %.

## Phase 4 — Faire la recette et décider de la mise à disposition

**Livrable attendu.** Un compte rendu avec les dates simulées, les résultats attendus et obtenus, les écarts corrigés et la décision de diffusion.

| Parcours | Vérification attendue |
|---|---|
| Cotonou et Porto-Novo | Confronter les horaires affichés aux références locales identifiées. Relever les écarts par prière et par date. |
| New York en voyage | Vérifier les deux changements d’heure et une consultation où le téléphone et la ville choisie sont à des dates différentes. |
| Ville sans mosquée référencée | Les horaires restent consultables pendant que la recherche de mosquées indique l’absence de fiche. |
| Très haute latitude | Tester une date où le soleil ne se lève ou ne se couche pas. Afficher le traitement validé en phase 1 et vérifier le calcul de la prochaine prière. |
| GPS refusé, réseau coupé, reprise le lendemain | Contrôler le lieu affiché, le changement de journée, la reprise de la session et les actions de récupération. |

Exécuter les tests de calcul, les tests d’interface et l’analyse statique. Rejouer les parcours sur l’iPhone 17 Pro Max simulé, sur Android et sur un téléphone physique pour la permission et le GPS réel.

**Critère de fin.** Les résultats de la recette sont rattachés à la version des règles testée. Les écarts qui affectent une heure affichée sont résolus ou explicitement pris en compte par la règle approuvée. L’équipe dispose des éléments pour décider de la mise à disposition.

## Pilotage

Chaque phase constitue un lot de travail. À sa clôture, présenter le livrable, les vérifications effectuées et les points encore ouverts, puis annoncer la phase suivante et attendre le feu vert du porteur du projet. La prochaine étape est la validation terrain à Cotonou et Porto-Novo.

## Rappels locaux facultatifs

La cloche de l’écran « Horaires de prière » ouvre cinq interrupteurs, tous désactivés à la première utilisation. L’autorisation système est demandée à la première activation. Chourouk reste un repère solaire. Toucher le nom d’une prière permet de choisir son mode. « Notification simple » utilise le son habituel du téléphone. « Adhan court » joue un extrait de 16 secondes à la réception lorsque les réglages sonores du système le permettent. Sur iPhone, « Adhan complet » lance la lecture intégrale si SajdaWay est au premier plan. Lorsque l’écran est verrouillé ou qu’une autre application est ouverte, le rappel demande à iOS de jouer l’extrait. Toucher la notification ouvre la lecture intégrale, qui peut continuer après le verrouillage. Le lecteur affiche la progression et permet de mettre en pause ou de reprendre. Les deux enregistrements sont disponibles hors ligne et peuvent être écoutés avant de choisir. Désactiver une prière conserve le son choisi pour sa prochaine activation.

Le lieu des rappels possède son propre réglage. « Fixer une ville » conserve cette ville, y compris pendant un voyage. En mode position, l’application actualise le lieu au premier plan lorsqu’une mesure autorisée est disponible. Consulter la fiche horaire d’une autre ville laisse la programmation intacte.

La programmation locale couvre le jour courant et les onze jours suivants. Elle est renouvelée à l’ouverture et au retour au premier plan. Un horaire indisponible est ignoré. Android utilise les alarmes précises lorsque l’autorisation est accordée et affiche un avertissement dans le cas contraire. « Tester un rappel » permet de sélectionner une prière activée et de vérifier son propre mode sonore sur écran verrouillé, après 30 secondes.

### Recette iPhone de la lecture intégrale

Au premier plan, le rappel utilise un lecteur compact avec pause, reprise et arrêt sur la page en cours. Les aperçus et les rappels partagent une sortie audio. Fermer un aperçu après le déclenchement d’un rappel laisse ce dernier se poursuivre.

Sur iOS 26 et versions ultérieures, la compilation de recette avec `--dart-define=SAJDAWAY_ALARM_TRIAL=true` propose « Tester l’alarme ». Cette commande demande l’autorisation AlarmKit puis programme une alarme unique dans 30 secondes, avec l’enregistrement entier converti en CAF. Relancer l’essai remplace cette seule alarme. « Annuler l’essai » la retire. Les rappels quotidiens gardent leur propre programmation.

Sur un iPhone physique, déclencher un essai puis verrouiller le téléphone. Chronométrer du premier au dernier son, relever une éventuelle coupure, répétition ou sonnerie système, puis arrêter l’alarme. Répéter depuis une autre application. L’option quotidienne « Alarme de prière » nécessite la confirmation des 2 min 34 sans interaction dans les deux situations.
