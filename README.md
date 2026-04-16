# scdev Sylius Template

A starter template for [scdev](https://github.com/ScaleCommerce-DEV/scdev) that scaffolds a Sylius e-commerce project with a working local development environment.

## What's included

- PHP 8.3 (Alpine) with all extensions Sylius requires (`intl pdo_mysql gd bcmath opcache exif zip`, installed via [install-php-extensions](https://github.com/mlocati/docker-php-extension-installer)) and `memory_limit=-1`
- Node.js + npm for building the shop/admin frontend (Webpack Encore)
- MySQL 8.0 database
- Composer and Symfony CLI dev server
- [Sylius Standard](https://github.com/Sylius/Sylius-Standard) scaffolded via `composer create-project sylius/sylius-standard` (the official starting point recommended by the [Sylius installation docs](https://docs.sylius.com/the-book/sylius-ce-installation)), then **upgraded to the latest `sylius/*` patches via `composer update`** (the sylius-standard meta-package ships a `composer.lock` that pins older versions; without this step a fresh install lands on an already-outdated core)
- Database schema, fixtures, and default admin user installed via `sylius:install`
- Shop/admin assets compiled via `npm run build` (Webpack Encore)
- HTTPS via scdev's shared Traefik router, with **`SYMFONY_TRUSTED_PROXIES=private_ranges`** so Symfony generates `https://` URLs behind the reverse proxy (without this, the admin login bounces and the Web Debug Toolbar hangs on "Loading…" — see Troubleshooting)
- Mailpit integration (`MAILER_DSN=smtp://mail:1025`) — all outgoing mail is caught
- Mutagen file sync (macOS) with `vendor/`, `var/`, `node_modules/`, `public/build/`, `public/media/`, `public/assets/`, and `.setup-complete` kept inside the container for speed

## Usage

```bash
scdev create sylius my-shop
cd my-shop
scdev setup
```

Setup takes several minutes (Composer pulls ~400 MB of dependencies). When it finishes, the shop is running at `https://my-shop.scalecommerce.site`.

## Default credentials

- **Storefront**: `https://my-shop.scalecommerce.site/`
- **Admin panel**: `https://my-shop.scalecommerce.site/admin/`
  - Email: `sylius@example.com`
  - Password: `sylius`

## What `scdev setup` does

1. Starts the Docker containers (app + MySQL)
2. Installs PHP extensions, Node.js, Composer, and Symfony CLI
3. Scaffolds Sylius via `composer create-project sylius/sylius-standard /tmp/app` and copies it into `/app`
4. Runs `composer update --with-all-dependencies sylius/sylius sylius/sylius-standard` — picks up the latest 2.x patch releases (see "What's included" for why this matters)
5. Runs `php bin/console sylius:install --no-interaction` — creates the database schema, loads fixtures, sets up the admin user
6. Runs `npm install && npm run build` — compiles the shop and admin frontend assets via Webpack Encore (must run after composer update because `package.json` has `file:vendor/sylius/sylius/...` entries)
7. Marks setup complete — the Symfony dev server starts automatically

Full script: [.scdev/commands/setup.just](.scdev/commands/setup.just).

## Development

Edit files in `src/`, `templates/`, or `config/` and refresh the browser — Symfony reloads on every request in dev mode.

Common commands:

```bash
scdev exec app composer require <package>                      # Add a PHP package
scdev exec app composer update sylius/* --with-all-dependencies # Upgrade Sylius to latest patches
scdev exec app php bin/console <command>                        # Run any Symfony console command
scdev exec app php bin/console doctrine:migrations:migrate      # Apply pending migrations
scdev exec app php bin/console sylius:fixtures:load default     # Reload default fixtures
scdev exec app php bin/console cache:clear                      # Clear the cache
scdev exec app npm run build                                    # Rebuild frontend assets
scdev exec app npm run watch                                    # Rebuild assets on change
scdev exec app bash                                             # Open an interactive shell
```

- `scdev db` — opens Adminer. Connect with server `db`, user `root`, password `sylius`, database `sylius`.
- `scdev mail` — opens Mailpit. All outgoing mail shows up here.
- `scdev logs -f app` — follow app container logs.
- `scdev update` — apply `.scdev/config.yaml` changes (env, image, command, volumes). `scdev restart` alone won't — it preserves the container.

## Customizing

- Change DB password / name in `.scdev/config.yaml` under `variables:`, then `scdev down -v` (removes DB volume so MySQL reinitializes with new credentials) and `scdev start`.
- After editing shop/admin assets under `assets/`, run `scdev exec app npm run build` or `scdev exec app npm run watch` to recompile.
- Any other `.scdev/config.yaml` change: `scdev update` diffs the config against running containers and recreates only what changed.

## Troubleshooting

### Admin shows "There is a new version of Sylius available"

Expected, but still worth knowing about. The Sylius admin runs a live check against Packagist on every login and reports when `sylius/sylius` has newer patches than what's installed. Even with this template's `composer update` step, the `sylius/*` constraints are governed by the `sylius/sylius-standard` meta-package, which itself is tagged less frequently than core patches.

To catch up manually at any time:

```bash
scdev exec app composer update sylius/* --with-all-dependencies
scdev exec app php bin/console doctrine:migrations:migrate --no-interaction   # if the upgrade adds migrations
scdev exec app npm install && scdev exec app npm run build                    # if vendor assets changed
```

### Stuck "Loading…" debug toolbar / admin login doesn't work / mixed-content errors in browser console

This shouldn't happen with this template — `SYMFONY_TRUSTED_PROXIES=private_ranges` is set in `.scdev/config.yaml`. If you forked the template and dropped that env var, add it back: Traefik terminates HTTPS and forwards HTTP to the Symfony server, so without it Symfony generates `http://` URLs inside the HTTPS page and the browser blocks them.

### Storefront 500s with "Asset manifest file … manifest.json does not exist"

Webpack Encore hasn't built. Either `scdev setup` was skipped (run it), or you ran `scdev down -v` which cleared `public/build`. The container's entrypoint auto-rebuilds on next start when the manifest is missing — `scdev restart` should be enough. If it persists, run `scdev exec app npm install && scdev exec app npm run build` manually.

### Config change isn't taking effect

`scdev restart` preserves the container. For env, image, command, or volume changes in `.scdev/config.yaml`, run `scdev update` — it diffs and recreates only what changed. Code changes (via bind mount / Mutagen) don't need any restart.

## Requirements

- [scdev](https://github.com/ScaleCommerce-DEV/scdev) installed
- Docker Desktop running

## Learn more

- Sylius documentation: https://docs.sylius.com
- Sylius Standard repo (what we scaffold via `composer create-project`): https://github.com/Sylius/Sylius-Standard
- Sylius core repo: https://github.com/Sylius/Sylius
- scdev documentation: https://github.com/ScaleCommerce-DEV/scdev
