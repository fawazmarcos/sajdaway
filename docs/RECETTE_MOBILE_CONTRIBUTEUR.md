# Recette mobile du contributeur

## Périmètre

La consultation est publique. L’ajout et le signalement utilisent la même session Sanctum. Le stockage sécurisé contient le jeton associé à l’URL de l’API. Le mot de passe n’est pas conservé par l’application. Les anciennes versions ne sauvegardaient aucun jeton, ce qui impose une première connexion après mise à jour.

Une réponse HTTP 401 déclenche une reconnexion en conservant le formulaire ouvert. L’envoi exige une nouvelle confirmation. Une interruption réseau ne déconnecte pas l’utilisateur. Les brouillons restent en mémoire tant que le formulaire est ouvert. La déconnexion efface le jeton local et tente sa révocation sur le serveur. Une erreur de révocation est signalée.

Les décisions de modération restent côté Laravel. Le client Flutter ne contient plus d’écran de traitement.

## Contrôles reproductibles

Depuis le dossier frontend, lancer `flutter analyze` et `flutter test`. Sur un simulateur dédié, renseigner sa position avec `xcrun simctl location <UDID> set 6.3608,2.4541` puis la retirer avec `xcrun simctl location <UDID> clear`. Cette position concerne tout le simulateur.

1. Se connecter depuis Proposer une mosquée. Refuser le GPS et placer le repère manuellement. Autoriser ensuite la position et vérifier le recentrage et la précision.
2. Annuler le choix de photo. Ajouter plusieurs images, retirer la deuxième et vérifier les aperçus. Limiter chaque fichier à 5 Mo et la sélection à cinq fichiers. Le sélecteur système donne accès aux seuls éléments choisis.
3. Quitter puis relancer l’application. Ouvrir une fiche et son signalement sans se reconnecter. Changer de motif et vérifier que les précisions restent saisies.
4. Dans un environnement de test isolé, vérifier les réponses 202 et la mise en attente avant publication. Invalider une session de test puis confirmer la conservation de la saisie et l’absence d’envoi automatique.
5. Se déconnecter depuis l’icône de compte. Relancer et vérifier que les actions protégées demandent une connexion.

## État du contrôle local

Le 9 décembre 2026, la connexion, le recentrage GPS simulé, le menu photo et la reprise du signalement après redémarrage ont été observés sur iPhone 17 Pro Max. Les essais automatisés couvrent notamment les pièces jointes avec un client HTTP simulé. Restent à vérifier sur appareils physiques iOS et Android la caméra, les photos natives et la précision sur place, ainsi que la réception complète des fichiers par Laravel. Aucun envoi réel lors de cette recette.
