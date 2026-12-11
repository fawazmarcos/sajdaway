<!doctype html>
<html lang="fr">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Confidentialité et conditions d’utilisation · SajdaWay</title>
<style>
body{margin:0;background:#fcfaf5;color:#193b34;font:1.05rem/1.65 system-ui,sans-serif}main{max-width:42rem;margin:auto;padding:2rem 1.25rem 4rem}h1,h2{font-family:Georgia,serif;line-height:1.2}h2{margin-top:2rem}a{color:#006351}footer{border-top:1px solid #cad7d0;margin-top:2rem;padding-top:1rem}
</style>
<main>
<header><strong>SajdaWay</strong><h1>Confidentialité et conditions d’utilisation</h1></header>
<h2>Rechercher autour de soi</h2>
<p>Avec votre autorisation, le téléphone utilise votre position pour demander au serveur les lieux proches dans le rayon choisi. Vous pouvez refuser cette permission, chercher par ville et modifier votre choix dans les réglages du téléphone. Pour proposer un lieu, vérifiez le repère à l’entrée accessible avant de l’envoyer. Cette position pourra devenir publique après modération.</p>
<h2>Compte, contributions et signalements</h2>
<p>Le service utilise votre adresse électronique pour le compte, sa récupération et les notifications. Les personnes habilitées à modérer peuvent examiner les propositions, photos, signalements et décisions. Une fois approuvés, les renseignements sur le lieu et les photos retenues peuvent être consultés publiquement. Vous choisissez dans votre compte votre signature et si vous souhaitez l’associer à une proposition.</p>
<p>Les originaux des photos sont conservés dans le stockage privé du service. Les images diffusées sont réencodées. Évitez d’envoyer des coordonnées personnelles ou des photos montrant une personne identifiable sans son accord.</p>
<h2>Cartes et itinéraires</h2>
<p>Pour afficher la carte, votre appareil demande des tuiles correspondant à la zone affichée aux serveurs OpenStreetMap. Ce fournisseur reçoit notamment l’adresse IP de la requête. À votre demande, SajdaWay transmet au moteur de routage piéton le point de départ et l’entrée de la mosquée. Le service du pilote, exploité par FOSSGIS, journalise ces requêtes. <a href="https://routing.openstreetmap.de/about.html">Fonctionnement et confidentialité du routage</a>. Si vous ouvrez un itinéraire dans une autre application, SajdaWay lui transmet la destination. <a href="https://osmfoundation.org/wiki/Privacy_Policy">Confidentialité d’OpenStreetMap</a>.</p>
<h2>Conditions de contribution</h2>
<p>Proposez un lieu accessible à la prière et indiquez les renseignements que vous avez pu vérifier. Partagez uniquement des textes et des images dont vous pouvez autoriser la diffusion publique dans SajdaWay. L’équipe peut demander une correction, refuser une proposition ou retirer une fiche. Depuis la fiche ou une photo, utilisez le signalement pour indiquer un doublon, une erreur ou un contenu inapproprié.</p>
<p>L’accès à un lieu peut changer après sa vérification. Respectez sur place les indications du responsable et les conditions d’accès. Les fonds cartographiques sont attribués aux contributeurs OpenStreetMap. <a href="https://www.openstreetmap.org/copyright">Attribution et licence des données</a>.</p>
<footer>
@if(config('app.publisher') && config('app.privacy_email'))
Éditeur : {{ config('app.publisher') }}. Pour une demande concernant vos données, écrivez à <a href="mailto:{{ config('app.privacy_email') }}">{{ config('app.privacy_email') }}</a>.
@else
Version de recette. Les coordonnées de l’éditeur doivent être confirmées avant l’ouverture publique.
@endif
</footer>
</main>
</html>
