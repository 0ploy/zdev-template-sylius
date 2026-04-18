# Scaffold Sylius project, install dependencies, initialize the database.
#
# Uses /tmp for scaffolding because composer create-project requires an empty
# directory. PHP's vendor/ uses relative paths, so copying the scaffolded
# project back to /app works without breaking autoload.

[no-exit-message]
default:
    scdev start -q
    @scdev step "Installing Symfony CLI"
    scdev exec app sh -c "wget -q https://get.symfony.com/cli/installer -O - | bash && cp \$HOME/.symfony5/bin/symfony /usr/local/bin/symfony"
    @scdev step "Scaffolding Sylius (this takes several minutes)"
    scdev exec app sh -c "rm -rf /tmp/app && composer create-project sylius/sylius-standard /tmp/app --no-interaction"
    @scdev step "Copying project files"
    scdev exec app sh -c "cp -r /tmp/app/. /app/ && rm -rf /tmp/app"
    @scdev step "Upgrading Sylius packages to latest patches (sylius-standard's lock pins older versions)"
    scdev exec app composer update --no-interaction --with-all-dependencies sylius/sylius sylius/sylius-standard
    @scdev step "Waiting for MySQL to accept connections"
    scdev exec app sh -c "until nc -z db 3306 2>/dev/null; do sleep 1; done"
    @scdev step "Installing Sylius (database, schema, fixtures, admin user)"
    scdev exec app php bin/console sylius:install --no-interaction
    @scdev step "Installing pnpm dependencies and building frontend assets"
    scdev exec app sh -c "pnpm install --no-audit --no-fund && pnpm run build"
    @scdev step "Finalizing setup"
    scdev exec app sh -c "grep -qxF '.setup-complete' .gitignore 2>/dev/null || echo '.setup-complete' >> .gitignore; touch .setup-complete"
    @scdev step "Setup complete! Sylius will start automatically."
    @echo "Default admin: sylius@example.com / sylius"
    scdev info
