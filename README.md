# zdev Sylius Template

A starter template for [zdev](https://github.com/0ploy/zdev) that scaffolds a Sylius e-commerce project with a working local development environment.

## What's included

- PHP 8.4 via ScaleCommerce's prebuilt [`docker-php-cli`](https://github.com/ScaleCommerce/docker-php-cli) image (`ghcr.io/scalecommerce/docker-php-cli:8.4.20`), which ships all extensions Sylius needs (`intl`, `pdo_mysql`, `gd`, `bcmath`, `opcache`, `exif`, `zip`, plus `apcu`, `redis`, `memcached`, etc.), Composer, Node.js, and pnpm already baked in — no runtime extension install
- [zpinit](https://github.com/0ploy/zpinit) as PID 1 in supervise mode; the Symfony CLI dev server runs as a supervised service (a crash keeps the container up and recoverable), with the Symfony CLI baked into `.zdev/Dockerfile`
- MySQL 8.0 database
- [Sylius Standard](https://github.com/Sylius/Sylius-Standard) scaffolded via `composer create-project sylius/sylius-standard` (the official starting point recommended by the [Sylius installation docs](https://docs.sylius.com/the-book/sylius-ce-installation)), then **upgraded to the latest `sylius/*` patches via `composer update`** at create time (the sylius-standard meta-package ships a `composer.lock` that pins older versions; without this step a fresh install lands on an already-outdated core)
- Database schema, fixtures, and default admin user installed via `sylius:install` on first boot (guarded, so it runs once per fresh database and never wipes an initialized one)
- Shop/admin assets compiled via `pnpm run build` (Webpack Encore) on first boot
- HTTPS via zdev's shared Traefik router, with **`SYMFONY_TRUSTED_PROXIES=private_ranges`** so Symfony generates `https://` URLs behind the reverse proxy (without this, the admin login bounces and the Web Debug Toolbar hangs on "Loading…" — see Troubleshooting)
- Mailpit integration (`MAILER_DSN=smtp://mail:1025`) — all outgoing mail is caught
- Mutagen file sync (macOS) with `vendor/`, `var/`, `node_modules/`, `public/build/`, `public/bundles/`, `public/media/`, `public/assets/`, and `.zdev/` kept inside the container for speed

## Usage

```bash
zdev create sylius my-shop
cd my-shop
zdev start
```

`zdev create` scaffolds the project (a few minutes: `composer create-project` + upgrade). The
first `zdev start` builds the image, installs deps, initializes the database, and builds assets —
also several minutes. When it finishes, the shop is running at `https://my-shop.0ploy.dev`.

## Default credentials

- **Storefront**: `https://my-shop.0ploy.dev/`
- **Admin panel**: `https://my-shop.0ploy.dev/admin/`
  - Email: `sylius@example.com`
  - Password: `sylius`

## How it works

**At create time**, `zdev create` runs [.zdev/scaffold.sh](.zdev/scaffold.sh) once, in a throwaway
container (no DB service): it scaffolds Sylius via `composer create-project`, upgrades the `sylius/*`
packages, and copies the source into your project (not `vendor/`/`node_modules/`, which install at
boot). After it succeeds, zdev renames the hook to `.zdev/scaffold.sh.disabled`.

**On every boot**, zpinit runs the steps in [.zdev/zpinit/entrypoint.d/](.zdev/zpinit/entrypoint.d/)
and then supervises the dev server:

1. `10-install.sh` — `composer install` (a no-op once `vendor/` is populated).
2. `20-database.sh` — waits for MySQL, then runs `sylius:install` **only if the database isn't
   initialized yet** (checks for the admin-user table). This one guard is important: `sylius:install`
   is destructive if re-run, so it must never fire on an already-set-up database. It's also what
   makes a teammate's first `zdev start` after cloning Just Work — their fresh DB gets initialized.
3. `30-assets.sh` — `pnpm install && pnpm run build` **only if `public/build` is missing**.

Because the server is supervised, a crash keeps the container up: `zdev exec` still works and
`zpctl restart app` brings it back after a fix.

## Development

Edit files in `src/`, `templates/`, or `config/` and refresh the browser — Symfony reloads on every request in dev mode.

Common commands:

```bash
zdev exec app composer require <package>                       # Add a PHP package
zdev exec app composer update sylius/* --with-all-dependencies # Upgrade Sylius to latest patches
zdev exec app php bin/console <command>                        # Run any Symfony console command
zdev exec app php bin/console doctrine:migrations:migrate      # Apply pending migrations
zdev exec app php bin/console sylius:fixtures:load default     # Reload default fixtures
zdev exec app php bin/console cache:clear                      # Clear the cache
zdev exec app pnpm run build                                   # Rebuild frontend assets
zdev exec app pnpm run watch                                   # Rebuild assets on change
zdev exec app bash                                             # Open an interactive shell
```

- `zdev db` — opens Adminer. Connect with server `db`, user `root`, password `sylius`, database `sylius`.
- `zdev mail` — opens Mailpit. All outgoing mail shows up here.
- `zdev logs -f app` — follow app container logs.
- `zdev update` — apply `.zdev/config.yaml` changes (env, image, command, volumes). `zdev restart` alone won't — it preserves the container.

## Customizing

- Change DB password / name in `.zdev/config.yaml` under `variables:`, then `zdev down -v` (removes DB volume so MySQL reinitializes with new credentials) and `zdev start`.
- Change the internal HTTP port by overriding `PORT` in `.zdev/config.yaml` `variables:` (defaults to `80`). Traefik terminates HTTPS externally, so this only affects the Symfony dev server inside the container.
- After editing shop/admin assets under `assets/`, run `zdev exec app pnpm run build` or `zdev exec app pnpm run watch` to recompile.
- Any other `.zdev/config.yaml` change: `zdev update` diffs the config against running containers and recreates only what changed.

## Troubleshooting

### Admin shows "There is a new version of Sylius available"

Expected, but still worth knowing about. The Sylius admin runs a live check against Packagist on every login and reports when `sylius/sylius` has newer patches than what's installed. Even with this template's `composer update` step, the `sylius/*` constraints are governed by the `sylius/sylius-standard` meta-package, which itself is tagged less frequently than core patches.

To catch up manually at any time:

```bash
zdev exec app composer update sylius/* --with-all-dependencies
zdev exec app php bin/console doctrine:migrations:migrate --no-interaction   # if the upgrade adds migrations
zdev exec app pnpm install && zdev exec app pnpm run build                    # if vendor assets changed
```

### Stuck "Loading…" debug toolbar / admin login doesn't work / mixed-content errors in browser console

This shouldn't happen with this template — `SYMFONY_TRUSTED_PROXIES=private_ranges` is set in `.zdev/config.yaml`. If you forked the template and dropped that env var, add it back: Traefik terminates HTTPS and forwards HTTP to the Symfony server, so without it Symfony generates `http://` URLs inside the HTTPS page and the browser blocks them.

### Storefront 500s with "Asset manifest file … manifest.json does not exist"

Webpack Encore hasn't built. The boot step `30-assets.sh` rebuilds automatically when `public/build` is missing, so `zdev restart` should be enough. If it persists, run `zdev exec app pnpm install && zdev exec app pnpm run build` manually.

### Config change isn't taking effect

`zdev restart` preserves the container. For env, image, command, or volume changes in `.zdev/config.yaml`, run `zdev update` — it diffs and recreates only what changed. Code changes (via bind mount / Mutagen) don't need any restart.

### `ghcr.io/scalecommerce/docker-php-cli:8.4.20` image pull fails

The image is published to GitHub Container Registry and should pull without authentication. If Docker reports an auth or not-found error, make sure your Docker daemon can reach `ghcr.io` (check proxy/VPN settings) and that you're not rate-limited. As a fallback, swap the image in `.zdev/config.yaml` for a public equivalent (e.g. `php:8.4-cli-alpine` plus manual extension install).

## Requirements

- [zdev](https://github.com/0ploy/zdev) installed
- Docker Desktop running
- Network access to `ghcr.io` to pull the `ghcr.io/scalecommerce/docker-php-cli:8.4.20` image (see [ScaleCommerce/docker-php-cli](https://github.com/ScaleCommerce/docker-php-cli))

## Learn more

- Sylius documentation: https://docs.sylius.com
- Sylius Standard repo (what we scaffold via `composer create-project`): https://github.com/Sylius/Sylius-Standard
- Sylius core repo: https://github.com/Sylius/Sylius
- zdev documentation: https://github.com/0ploy/zdev
- Base PHP image: https://github.com/ScaleCommerce/docker-php-cli
