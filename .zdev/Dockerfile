# Sylius dev image: scalecommerce PHP 8.4 CLI + zpinit as PID 1 (supervise mode).
#
# The base image already bakes composer, Node, pnpm, and the PHP extensions
# Sylius needs. We add zpinit/zpctl and the Symfony CLI (the base image has no
# symfony binary), so nothing is downloaded at runtime.
#
# Supervise mode (no CMD): zpinit runs entrypoint.d/ (composer install, guarded
# DB install, guarded asset build) then supervises the dev server. A crash keeps
# the container up and `zdev exec`-able.
FROM ghcr.io/scalecommerce/docker-php-cli:8.4.20

COPY --from=ghcr.io/0ploy/zpinit:latest /usr/local/bin/zpinit /usr/local/bin/
COPY --from=ghcr.io/0ploy/zpinit:latest /usr/local/bin/zpctl  /usr/local/bin/

# Symfony CLI (dev server). Base image already has composer/node/pnpm/extensions.
RUN wget -qO- https://get.symfony.com/cli/installer | bash \
 && mv "$HOME/.symfony5/bin/symfony" /usr/local/bin/symfony

COPY .zdev/zpinit/ /etc/zpinit/

WORKDIR /app
# No CMD -> zpinit runs entrypoint.d/ then supervises services/ (mode 3).
ENTRYPOINT ["zpinit"]
