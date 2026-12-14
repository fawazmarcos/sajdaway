# Finition mobile de SajdaWay

Le [symbole maître](sajdaway.svg) dessine une porte de mosquée dans un repère de carte. Le vert profond (#064F45) et le sable clair (#FFE7AD) gardent le motif lisible sur une petite icône. Les écrans de lancement iOS et Android affichent ce symbole pendant le démarrage natif. Dès que Flutter peut dessiner l’accueil, l’utilisateur peut commencer sa recherche.

## Éléments revus

- L’icône d’accueil, les icônes système iOS, l’icône adaptative Android et l’en-tête mobile partagent le même dessin.
- Une mosquée sans illustration spécifique utilise le visuel neutre de SajdaWay. Les illustrations des trois lieux fictifs du jeu de démonstration restent associées à leurs fiches. La galerie donne la priorité aux photos publiées.
- La connexion et le profil indiquent « © 2026 MacoTech » près du lien vers les informations publiques. L’attribution des cartes reste affichée.
- Les contrôles standard de Flutter disposent des traductions françaises, notamment pour le retour, la fermeture et les actions d’accessibilité.

## Avant distribution

1. **Signature Android.** Le type de build release utilise encore la clé de debug. Configurer la signature de distribution dans l’environnement sécurisé de livraison et vérifier le certificat du bundle.
2. **Environnement public.** Fournir une URL HTTPS pour SAJDAWAY_API_URL. Contrôler la connexion, les courriels, les photos et la page publique d’informations sur cet environnement. Les coordonnées du simulateur et les fiches fictives servent à la recette locale.
3. **Recette sur appareils.** Contrôler le lancement à froid depuis l’icône sur un iPhone et sur Android, y compris sous un thème sombre, puis tester les permissions et les parcours sous réseau mobile.
4. **Présentation en boutique.** Préparer les captures à partir de lieux dont les informations et les droits photo sont vérifiés. Vérifier le nom de l’éditeur, les coordonnées de support et les déclarations de confidentialité sur chaque compte boutique.

La décision d’ouverture du pilote et ses vérifications terrain sont suivies dans le [dossier M10](../recette/m10/DECISION_PILOTE.md).
