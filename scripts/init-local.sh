#!/bin/sh
# Only initialize a fresh checkout. Never rotate a key or migrate an existing pilot.
set -eu
cd "$(dirname "$0")/../backend"
for path in .env database/database.sqlite bootstrap/cache/config.php; do
  if [ -e "$path" ] || [ -L "$path" ]; then
    echo "Initialisation annulée. $path existe déjà." >&2
    exit 1
  fi
done
if [ "${APP_ENV:-local}" != local ] || [ -n "${DB_URL:-}${DB_DATABASE:-}${APP_KEY:-}" ]; then
  echo "Utilisez un terminal local sans configuration de base ou clé héritée." >&2
  exit 1
fi
export APP_ENV=local DB_CONNECTION=sqlite DB_DATABASE="$PWD/database/database.sqlite" MAIL_MAILER=log
composer install --no-interaction --prefer-dist --no-progress
umask 077
set -C
cat .env.example > .env
: > database/database.sqlite
php artisan key:generate
php artisan migrate --no-interaction
