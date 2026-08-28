#!/bin/sh
# Create-time scaffold hook. `zdev create` runs this ONCE, in a throwaway
# container (no DB service, entrypoint overridden to a shell). It generates the
# project SOURCE only; deps install and the database initializes at first boot
# (see zpinit/entrypoint.d/). The DB can't be set up here — there's no db
# service in the throwaway.
#
# composer create-project needs an empty dir, but /app holds .zdev/, so we
# scaffold into /tmp and copy the source to /app — not vendor/, node_modules/ or
# var/ (container-only, in mutagen.ignore; installed/regenerated at boot).
# We also upgrade Sylius past sylius-standard's pinned lock here, so the
# committed composer.lock is current; boot then just `composer install`s it.
#
# After a successful `zdev create`, zdev renames this to scaffold.sh.disabled.
set -eu

composer create-project sylius/sylius-standard /tmp/app --no-interaction
cd /tmp/app
composer update --no-interaction --with-all-dependencies sylius/sylius sylius/sylius-standard
find . -mindepth 1 -maxdepth 1 \
  ! -name vendor ! -name node_modules ! -name var \
  -exec cp -a {} /app/ \;
rm -rf /tmp/app
