# Prier sur place

Une personne qui cherche une mosquée pour la Joumou’a ouvre les filtres à droite du champ de recherche, sélectionne ce critère puis touche **Appliquer**. Le bouton indique le nombre de critères actifs. Fermer le panneau avant validation conserve la recherche en cours. Elle peut le combiner avec un espace de prière pour les femmes ou la possibilité de faire ses ablutions. Une fiche doit satisfaire tous les critères sélectionnés. Une recherche sans résultat signifie qu’aucune fiche publiée de la zone ne confirme tous ces renseignements. Les lieux dont les équipements restent inconnus sont visibles dans la recherche générale.

## De la proposition à la fiche

Lors d’une proposition de mosquée, le contributeur peut répondre uniquement aux questions qu’il connaît. Il peut préciser où se trouve l’entrée de l’espace pour les femmes lorsqu’il en confirme l’existence. Le modérateur examine les renseignements avant de publier la nouvelle fiche et peut demander une correction.

Sur une mosquée déjà publiée, un contributeur connecté peut suggérer un changement. Chaque renseignement passe en modération séparément. Dans le portail web, ouvrir **Prier sur place**, comparer la proposition avec la valeur publique et décider. Une proposition rejetée laisse la valeur publique en place. En cas de propositions concurrentes, le portail empêche une décision fondée sur une ancienne valeur d’écraser une décision plus récente.

La fiche affiche **Non renseigné** jusqu’à la première validation. Ensuite, **Oui** ou **Non** est accompagné de la date de décision en modération. Cette date indique quand l’équipe a validé l’information. Les mosquées déjà publiées démarrent sans valeur présumée.

## Contrat API v1

Le détail public d’une mosquée renvoie les réponses vérifiées sous `data.prayer`. Les clés possibles sont `jumuah`, `women_space` et `ablutions`. Chaque réponse contient `available`, `verified_on` au format AAAA-MM-JJ et, le cas échéant, `entrance`. Une clé absente correspond à « Non renseigné ».

Les contributions acceptent un objet facultatif `prayer`. Pour une mosquée existante, envoyer cet objet par `POST /api/v1/mosques/{id}/prayer` avec un jeton contributeur. Les réponses possibles sont `yes` et `no`. La clé facultative `women_entrance` accepte une indication de 200 caractères lorsque `women_space` vaut `yes`. Une proposition acceptée reçoit HTTP 202. Une proposition déjà en attente du même auteur pour le même renseignement reçoit HTTP 409.

Les trois clés de filtre acceptent la valeur `1` sur `GET /api/v1/mosques` et sur les recherches `POST /api/v1/mosques/nearby` et `POST /api/v1/mosques/area`.

## Recette terrain

1. Avec l’accord d’un responsable du lieu, vérifier la tenue de la prière du vendredi, l’accès à l’espace pour les femmes et la disponibilité des ablutions. Laisser sans réponse ce qui reste incertain.
2. Proposer les réponses depuis la fiche. Avant validation, contrôler que le filtre Joumou’a conserve ses résultats précédents.
3. Faire examiner chaque réponse dans le portail web. Actualiser la fiche et vérifier la date, l’indication d’entrée et la présence du lieu dans les recherches correspondantes.
