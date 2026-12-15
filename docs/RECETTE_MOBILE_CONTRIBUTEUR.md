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

## M02-C · 9 décembre 2026

Recette technique réalisée par Codex. Les essais utilisent une base SQLite distincte du pilote. Les deux identités, les fiches et les jetons de test ont été créés pour cette recette. La migration du profil a été annulée puis réappliquée sur la base isolée.

| Parcours | Résultat observé |
| --- | --- |
| Confidentialité | B ne voit aucun dépôt de A dans son historique et reçoit 403 en tentant de publier. Après attribution du rôle de modérateur à B dans la base isolée, deux fiches sont publiées. Seule la fiche signée affiche le pseudonyme, sans nom privé ni adresse. Liste et détail reflètent le changement de pseudonyme. Un retour au mode anonyme retire la signature sans réapparition après réactivation. |
| Récupération | Une tâche Laravel isolée a envoyé un courriel SMTP à un alias de test. Réception confirmée dans la boîte principale Gmail. Le code a fonctionné une seule fois via HTTP. L’ancien mot de passe et les deux jetons de A ont été refusés. La session de B est restée valide. Le nouveau mot de passe permet la connexion. La modification suivante invalide le nouveau jeton. |
| Persistance iOS | Sur iPhone 17 Pro Max simulé, une seconde instance de session a relu le jeton du trousseau. Une panne réseau injectée à la déconnexion a laissé le jeton en attente. Après restauration, aucune session locale active. La reprise contre Laravel a abouti puis le jeton a reçu 401. |
| Accessibilité | Test Flutter à 320 × 568, texte à 160 %, clavier simulé de 230 pixels. Les actions restent accessibles par défilement. Les six rendus ci-dessous proviennent du simulateur avec données fictives, avant la correction du masquage en saisie. |

[Connexion](recette/m02/qa-login.png) · [Inscription](recette/m02/qa-register.png) · [Profil](recette/m02/qa-profile.png) · [Modification](recette/m02/qa-change.png) · [Demande de code](recette/m02/qa-forgot.png) · [Réinitialisation](recette/m02/qa-reset.png)

### Contrôles de clôture sur appareils physiques

Le responsable de recette vérifie chaque point sur iOS et Android avec deux comptes dédiés. Inscrire appareil, version, résultat et date. Le worker Laravel doit utiliser le transport SMTP prévu sur la base de recette. Ne pas joindre le code ni les identifiants aux captures.

1. Fermer le processus après connexion, relancer et ouvrir ajout puis signalement sans ressaisie. Vérifier aussi la reprise du brouillon après expiration.
2. Demander le courriel, coller le code reçu dans l’application, contrôler le clavier et le remplissage automatique, puis tester les sessions sur les deux appareils.
3. En mode avion, se déconnecter puis relancer. Rétablir le réseau et remettre l’application au premier plan. Vérifier que le jeton est révoqué et que le second compte fonctionne toujours.
4. Vérifier la lisibilité avec texte agrandi et les annonces VoiceOver et TalkBack. Soumettre le bilan au porteur du produit.

### Accueil et zone de recherche

Sur une installation neuve, sans permission de localisation, vérifier que l’accueil invite à chercher autour de soi, choisir une ville ou explorer l’annuaire mondial. Seule l’action de localisation peut déclencher la demande de permission. Une ville choisie et le choix explicite de l’annuaire mondial sont mémorisés pour la prochaine ouverture.

Avec la permission accordée et le mode proximité actif, simuler une position puis ouvrir l’accueil. La première recherche doit porter sur les fiches publiées à moins de 5 km, triées à vol d’oiseau. Dans une zone sans résultat, élargir successivement à 10, 20 et 50 km. Le point de départ et les filtres doivent rester identiques. En cas d’échec de localisation au démarrage, vérifier que l’accueil propose une reprise manuelle et que des résultats mondiaux ne se substituent pas aux résultats locaux.
