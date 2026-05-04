# Scaffold Sylius project, install dependencies, initialize the database.
#
# Uses /tmp for scaffolding because composer create-project requires an empty
# directory. PHP's vendor/ uses relative paths, so copying the scaffolded
# project back to /app works without breaking autoload.

[no-exit-message]
default:
    zdev start -q
    @zdev step "Installing Symfony CLI"
    zdev exec app sh -c "wget -q https://get.symfony.com/cli/installer -O - | bash && cp \$HOME/.symfony5/bin/symfony /usr/local/bin/symfony"
    @zdev step "Scaffolding Sylius (this takes several minutes)"
    zdev exec app sh -c "rm -rf /tmp/app && composer create-project sylius/sylius-standard /tmp/app --no-interaction"
    @zdev step "Copying project files"
    zdev exec app sh -c "cp -r /tmp/app/. /app/ && rm -rf /tmp/app"
    @zdev step "Upgrading Sylius packages to latest patches (sylius-standard's lock pins older versions)"
    zdev exec app composer update --no-interaction --with-all-dependencies sylius/sylius sylius/sylius-standard
    @zdev step "Waiting for MySQL to accept connections"
    zdev exec app sh -c "until nc -z db 3306 2>/dev/null; do sleep 1; done"
    @zdev step "Installing Sylius (database, schema, fixtures, admin user)"
    zdev exec app php bin/console sylius:install --no-interaction
    @zdev step "Installing pnpm dependencies and building frontend assets"
    zdev exec app sh -c "pnpm install && pnpm run build"
    @zdev step "Finalizing setup"
    zdev exec app sh -c "grep -qxF '.setup-complete' .gitignore 2>/dev/null || echo '.setup-complete' >> .gitignore; touch .setup-complete"
    @zdev step "Setup complete! Sylius will start automatically."
    @echo "Default admin: sylius@example.com / sylius"
    zdev info
