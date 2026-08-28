#!/bin/sh
# Boot step 2: initialize the database — ONCE, idempotently.
#
# `sylius:install` creates the schema, loads fixtures, and creates the admin
# user. It is NOT safe to re-run: with --no-interaction it drops and recreates
# the database, wiping your data. So we guard it: only install when the admin
# user table doesn't exist yet. This is correct for both the first boot after
# `zdev create` AND a teammate's first boot after cloning (fresh DB volume) —
# each empty DB gets initialized; a populated one is left alone.
set -eu
cd /app

# Wait until the DB server accepts a connection (the `sylius` database is created
# empty by the db service; a plain SELECT 1 succeeds once it's reachable).
until php bin/console doctrine:query:sql "SELECT 1" >/dev/null 2>&1; do
  echo "[20-database] waiting for database..."
  sleep 2
done

# Already initialized? (admin user table present) -> nothing to do.
if php bin/console doctrine:query:sql "SELECT 1 FROM sylius_admin_user LIMIT 1" >/dev/null 2>&1; then
  echo "[20-database] already initialized, skipping sylius:install"
else
  echo "[20-database] installing Sylius (schema, fixtures, admin user)..."
  php bin/console sylius:install --no-interaction
fi
