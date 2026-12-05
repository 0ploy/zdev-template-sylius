# zdev Sylius Template

[Sylius](https://sylius.com) is an open-source e-commerce framework built on Symfony. This [zdev](https://github.com/0ploy/zdev) template creates a ready-to-use local shop: storefront, administration and sample data, served over HTTPS.

## Quickstart

```bash
zdev create sylius my-shop
cd my-shop
zdev start
```

Or in the zdev desktop app: **New project** → *sylius*.

The first start takes a few minutes (install, fixtures, asset build). Then:

| | |
|---|---|
| Storefront | `https://my-shop.0ploy.dev` |
| Administration | `https://my-shop.0ploy.dev/admin`, login `sylius@example.com` / `sylius` |

(`0ploy.dev` is zdev's default domain; `zdev open` opens the shop.)

## Services

| Service | What | Access |
|---|---|---|
| `app` | PHP 8.5, latest Sylius 2, Symfony dev server, Webpack Encore | the URLs above, `zdev exec app bash` |
| `db` | MySQL 8.4 LTS | `zdev open db` (Adminer: server `db`, user `root`, password `sylius`) |
| Mail | Mailpit catches every mail the shop sends | `zdev open mail` |

## Commands

```bash
zdev run console <command>     # bin/console, e.g. cache:clear, doctrine:migrations:migrate
zdev run composer <command>    # composer, e.g. require <package>
zdev run pnpm run build        # rebuild the assets (pnpm run watch: on every change)
zdev run                       # all project commands
```

Twig and PHP changes show on reload; asset changes under `assets/` need `zdev run pnpm run build`.

## Further information

- **How it starts:** `zdev create` scaffolds the latest Sylius Standard once and updates the `sylius/*` packages (`.zdev/scaffold.sh`). Every `zdev start` runs `composer install`; the first one also runs `sylius:install` (schema, fixtures, admin user) and builds the assets (`.zdev/zpinit/entrypoint.d/`). A teammate who clones the project just runs `zdev start`.
- **Supervised:** the dev server runs under [zpinit](https://github.com/0ploy/zpinit). A crash keeps the container up; `zdev exec app zpctl restart app` brings it back.
- **Configuration:** `.zdev/config.yaml` (database name and password under `variables:`). `zdev start` applies changes; `zdev restart` keeps the containers as they are.
- **Image:** `.zdev/Dockerfile`, built on ScaleCommerce's [docker-php-cli](https://github.com/ScaleCommerce/docker-php-cli) with Composer and the Symfony CLI pinned.
- **"A new version of Sylius is available" in the admin:** `zdev run composer update 'sylius/*' --with-all-dependencies`, then `zdev run console doctrine:migrations:migrate`.
- **Storefront 500 "manifest.json does not exist":** `zdev run pnpm install && zdev run pnpm run build`.

[Sylius docs](https://docs.sylius.com) · [zdev docs](https://github.com/0ploy/zdev) · [Template authoring guide](https://github.com/0ploy/zdev/blob/main/docs/templates.md)
