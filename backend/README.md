<p align="center"><a href="https://laravel.com" target="_blank"><img src="https://raw.githubusercontent.com/laravel/art/master/logo-lockup/5%20SVG/2%20CMYK/1%20Full%20Color/laravel-logolockup-cmyk-red.svg" width="400" alt="Laravel Logo"></a></p>

<p align="center">
<a href="https://github.com/laravel/framework/actions"><img src="https://github.com/laravel/framework/workflows/tests/badge.svg" alt="Build Status"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/dt/laravel/framework" alt="Total Downloads"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/v/laravel/framework" alt="Latest Stable Version"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/l/laravel/framework" alt="License"></a>
</p>

## About Laravel

Laravel is a web application framework with expressive, elegant syntax. We believe development must be an enjoyable and creative experience to be truly fulfilling. Laravel takes the pain out of development by easing common tasks used in many web projects, such as:

- [Simple, fast routing engine](https://laravel.com/docs/routing).
- [Powerful dependency injection container](https://laravel.com/docs/container).
- Multiple back-ends for [session](https://laravel.com/docs/session) and [cache](https://laravel.com/docs/cache) storage.
- Expressive, intuitive [database ORM](https://laravel.com/docs/eloquent).
- Database agnostic [schema migrations](https://laravel.com/docs/migrations).
- [Robust background job processing](https://laravel.com/docs/queues).
- [Real-time event broadcasting](https://laravel.com/docs/broadcasting).

Laravel is accessible, powerful, and provides tools required for large, robust applications.

## Learning Laravel

Laravel has the most extensive and thorough [documentation](https://laravel.com/docs) and video tutorial library of all modern web application frameworks, making it a breeze to get started with the framework.

In addition, [Laracasts](https://laracasts.com) contains thousands of video tutorials on a range of topics including Laravel, modern PHP, unit testing, and JavaScript. Boost your skills by digging into our comprehensive video library.

You can also watch bite-sized lessons with real-world projects on [Laravel Learn](https://laravel.com/learn), where you will be guided through building a Laravel application from scratch while learning PHP fundamentals.

## Agentic Development

Laravel's predictable structure and conventions make it ideal for AI coding agents like Claude Code, Cursor, and GitHub Copilot. Install [Laravel Boost](https://laravel.com/docs/ai) to supercharge your AI workflow:

```bash
composer require laravel/boost --dev

php artisan boost:install
```

Boost provides your agent 15+ tools and skills that help agents build Laravel applications while following best practices.

## Contributing

Thank you for considering contributing to the Laravel framework! The contribution guide can be found in the [Laravel documentation](https://laravel.com/docs/contributions).

## Code of Conduct

In order to ensure that the Laravel community is welcoming to all, please review and abide by the [Code of Conduct](https://laravel.com/docs/contributions#code-of-conduct).

## Security Vulnerabilities

If you discover a security vulnerability within Laravel, please send an e-mail to Taylor Otwell via [taylor@laravel.com](mailto:taylor@laravel.com). All security vulnerabilities will be promptly addressed.

## License

The Laravel framework is open-sourced software licensed under the [MIT license](https://opensource.org/licenses/MIT).

## Portail de modération

Le serveur Laravel sert directement les vues Blade et les fichiers de public. Ouvrir `/moderation` sur la même origine. Aucun serveur JavaScript séparé ni migration supplémentaire pour M07-A. Le pilote local utilise [la connexion web](http://127.0.0.1:8765/moderation/connexion).

- GET et POST `/moderation/connexion` utilisent le garde web et le limiteur de connexion partagé avec l’API (5 essais par minute et par couple adresse/IP, 30 par IP).
- GET `/moderation` exige une session valide et la capacité `moderate`. Appliquer le même groupe aux futures actions métier.
- POST `/moderation/deconnexion` invalide la session courante. Les formulaires exigent la protection CSRF Laravel. Les jetons mobiles restent indépendants.
- En production, servir exclusivement en HTTPS, désactiver le débogage et vérifier SESSION_SECURE_COOKIE=true, SESSION_HTTP_ONLY=true et SESSION_SAME_SITE=lax. Utiliser les sessions en base, un cache partagé entre instances et des identifiants distincts des comptes de démonstration. Le délai d’inactivité suit SESSION_LIFETIME.

### Tableau de bord M07-B

GET `/moderation` calcule les indicateurs à chaque consultation. Le bouton Actualiser relance cette lecture. Aucune tâche programmée ni bibliothèque de graphiques à installer. Le périmètre couvre toute la base du pilote Cotonou, sans filtre géographique. Avant d’ouvrir une autre ville, définir les droits territoriaux.

Les publications suivent la visibilité publique. Les deux compteurs de travail retiennent uniquement le statut `pending`. Le délai d’attente d’une proposition corrigée commence au dernier renvoi. Le graphique représente les premiers dépôts, tous statuts confondus, pour les six jours précédents et la journée en cours au Bénin. Le tableau associé restitue les nombres exacts. Les cinq dossiers les plus anciens et les six dernières mises à jour sont bornés en SQL. L’activité montre un état par dossier. Elle ne remplace pas le journal des décisions prévu en M07-E.

Si une requête d’indicateurs échoue, le serveur retourne 503 avec une option de reprise. Les informations de session, les notes et les coordonnées des contributeurs ne font pas partie des agrégats.

### Examen des propositions M07-C

Les routes exigent une session web et la capacité `moderate`.

| Méthode et chemin | Contrat |
|---|---|
| GET /moderation/propositions | 15 demandes en attente par page, par dépôt initial croissant. Recherche littérale q sur nom, ville ou adresse (100 caractères). Le paramètre filter accepte initial, corrected ou photos. |
| GET /moderation/propositions/{id} | Version, demande précédente, coordonnées et fiches publiées similaires. |
| GET /moderation/propositions/{id}/photos/{photo} | JPEG privé sans EXIF. Dossier ou photo hors périmètre en 404. |
| POST /moderation/propositions/{id}/decision | Formulaire CSRF avec revision et status obligatoires. Succès par redirection vers la file. |

Une publication (`published`) exige dans `distinct_from[]` la liste exacte des fiches confirmées distinctes. Vérifier la proximité à 100 m et les correspondances de nom ou d’adresse. Une demande de correction (`needs_correction`) ou un refus (`rejected`) exige une justification dans `moderator_note`, limitée à 2 000 caractères et communiquée au contributeur. Les erreurs de validation redirigent vers le formulaire. Réponse 409 sur version périmée, décision concurrente ou comparaison obsolète. Une photo manquante à la publication annule la transaction avec réponse 503.

La carte transmet les coordonnées à OpenStreetMap sur action du modérateur. Les coordonnées restent lisibles sans carte. La notification après validation nécessite un worker Laravel actif et un transport mail configuré.

### Traitement des signalements M07-D

Appliquer la migration `2026_12_09_234000_add_withdrawal_to_mosque_reports`. La colonne nullable `withdrawal` distingue le retrait de photo ou de fiche des résolutions simples. Avant tout retour arrière, sauvegarder ce champ. Supprimer la colonne ne restaure aucun contenu archivé.

| Route web protégée | Comportement |
|---|---|
| GET /moderation/signalements | File en attente, 15 par page, plus anciens en premier. Recherche q par nom ou numéro, filtres target (photo ou mosque) et reason (motif du dépôt). |
| GET /moderation/signalements/{id} | Motif, précisions, état du contenu et aperçu de la cible publiée. Une cible retirée peut encore faire l’objet d’une réponse. |
| POST /moderation/signalements/{id}/decision | Session web, capacité moderate, CSRF et limite de 30 par minute. Succès par redirection vers la file, erreur de validation par retour au formulaire, conflit 409 si le dossier ou la cible a changé. |

Le formulaire exige status (resolved ou dismissed) et moderator_note (interne). Seul reporter_reply, facultatif, est partagé avec le déclarant. Limite de 2 000 caractères pour chacun des textes. Le retrait facultatif exige resolved, withdrawal (photo ou mosque) et confirm=1. La cible est liée au signalement. Le navigateur ne peut pas fournir de photo_id ni de mosque_id.

Une photo retirée disparaît de la galerie et du décompte des contributions. La fiche et ses autres images restent publiques. Le retrait de la fiche archive aussi les photos associées. Aucun fichier n’est supprimé. Les autres dossiers liés restent à traiter. En cas de conflit, la transaction annule la décision et le retrait. Le worker envoie la notification au déclarant après validation. Le mobile relit les changements à la prochaine consultation ou actualisation. L’API de décision existante conserve son comportement sans retrait automatique.

### Journal de modération M07-E

Appliquer `2026_12_09_235000_create_moderation_events_table` avant d’activer les nouveaux chemins d’écriture. Suspendre les décisions et les renvois pendant la reprise pour ne pas perdre d’événement à la bascule. PostgreSQL doit autoriser la création de la fonction de protection et du déclencheur. Le retour arrière est bloqué dès qu’il existe une entrée native. Sauvegarder la base et prévoir une correction en avant.

- GET `/moderation/journal` liste 20 événements par page, du plus récent au plus ancien. Les paramètres facultatifs sont actor (identifiant du modérateur), number (numéro de dossier), action, from, until et page. Les dates AAAA-MM-JJ sont inclusives en heure du Bénin. Un numéro peut être commun à plusieurs types de dossier.
- GET `/moderation/journal/{kind}/{id}` affiche la chronologie d’une proposition (proposal), d’un signalement (report) ou d’une fiche (mosque). La fiche regroupe les décisions qui lui sont liées. La liste principale exclut les notes et réponses. Les deux vues exigent la session web et la capacité moderate.
- Une décision avec retrait est enregistrée une seule fois sous l’action de retrait. Une correction renvoyée conserve son numéro de version sans identifier le contributeur. Le dépôt initial est lu depuis le dossier et ne compte pas comme décision. L’identifiant de l’opérateur reste enregistré. Son nom affiché est celui du compte actuel, sans copie de son adresse e-mail.
- La reprise se limite aux dates et décisions disponibles dans les tables métier. Aucun opérateur absent ni ancien texte écrasé n’est inventé. Les entrées reconstruites portent la mention « Repris de l’historique ».
- Les écritures métier et le journal partagent la même transaction. Les déclencheurs interdisent les mises à jour et suppressions, ainsi que TRUNCATE sous PostgreSQL et le remplacement par identifiant sous SQLite. Ces protections ne résistent pas à un administrateur capable de supprimer les déclencheurs. Séparer les droits d’exploitation et de migration et protéger les sauvegardes contenant les justifications.
