# Sylius dev image: scalecommerce PHP 8.5 CLI + zpinit as PID 1 (supervise mode).
#
# The base image already bakes composer, Node, pnpm, and the PHP extensions
# Sylius needs. We add zpinit/zpctl and the Symfony CLI (the base image has no
# symfony binary), so nothing is downloaded at runtime.
#
# Supervise mode (no CMD): zpinit runs entrypoint.d/ (composer install, guarded
# DB install, guarded asset build) then supervises the dev server. A crash keeps
# the container up and `zdev exec`-able.
FROM ghcr.io/scalecommerce/docker-php-cli:8.5.6-r1

COPY --from=ghcr.io/0ploy/zpinit:0.12.0 /usr/local/bin/zpinit /usr/local/bin/
COPY --from=ghcr.io/0ploy/zpinit:0.12.0 /usr/local/bin/zpctl  /usr/local/bin/

# The base image installs Alpine's composer package, which brings a second,
# bare PHP (php84) that Alpine builds it for. Remove both, so only the image's
# PHP is left and nothing can pick the wrong one, and add Composer pinned.
RUN PHP=$(readlink -f /usr/bin/php) \
 && apk del --no-cache composer php84 php84-phar php84-curl php84-iconv php84-mbstring php84-openssl php84-zip >/dev/null \
 && ln -sf "$PHP" /usr/bin/php \
 && ! command -v php84
COPY --from=composer:2.11.3 /usr/bin/composer /usr/bin/composer.phar
RUN printf '#!/bin/sh\nexec php /usr/bin/composer.phar "$@"\n' > /usr/bin/composer \
 && chmod 755 /usr/bin/composer

# The Symfony CLI (dev server), from its release, pinned.
ARG SYMFONY_CLI_VERSION=5.23.0
RUN SF_ARCH=$(uname -m | sed 's/x86_64/amd64/;s/aarch64/arm64/') \
 && wget -qO- "https://github.com/symfony-cli/symfony-cli/releases/download/v${SYMFONY_CLI_VERSION}/symfony-cli_linux_${SF_ARCH}.tar.gz" \
    | tar -xz -C /usr/local/bin symfony

# The dev server always runs on the image's PHP: the Symfony CLI otherwise
# looks for a version a project names (Sylius Standard's .platform.app.yaml
# says php:8.4).
ENV SYMFONY_CLI_PHP_BINARY_PATH=/usr/bin/php

COPY .zdev/zpinit/ /etc/zpinit/

WORKDIR /app
# No CMD -> zpinit runs entrypoint.d/ then supervises services/ (mode 3).
ENTRYPOINT ["zpinit"]
