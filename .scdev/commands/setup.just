# Scaffold Sylius project, install dependencies, initialize the database.
#
# Uses /tmp for scaffolding because composer create-project requires an empty
# directory. PHP's vendor/ uses relative paths, so copying the scaffolded
# project back to /app works without breaking autoload.

[no-exit-message]
default:
    scdev start -q
    @echo ""
    @echo "Installing PHP extensions (intl, pdo_mysql, gd, bcmath, opcache, exif, zip) and Node.js..."
    scdev exec app sh -c "apk add --no-cache bash git unzip nodejs npm && printf 'memory_limit=-1\n' > /usr/local/etc/php/conf.d/zz-sylius.ini && wget -qO /usr/local/bin/install-php-extensions https://github.com/mlocati/docker-php-extension-installer/releases/latest/download/install-php-extensions && chmod +x /usr/local/bin/install-php-extensions && install-php-extensions intl pdo_mysql gd bcmath opcache exif zip"
    @echo ""
    @echo "Installing Composer and Symfony CLI..."
    scdev exec app sh -c "wget -qO- https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer && wget -q https://get.symfony.com/cli/installer -O - | bash && cp \$HOME/.symfony5/bin/symfony /usr/local/bin/symfony"
    @echo ""
    @echo "Scaffolding Sylius (this takes several minutes)..."
    scdev exec app sh -c "rm -rf /tmp/app && composer create-project sylius/sylius-standard /tmp/app --no-interaction"
    @echo ""
    @echo "Copying project files..."
    scdev exec app sh -c "cp -r /tmp/app/. /app/ && rm -rf /tmp/app"
    @echo ""
    @echo "Upgrading Sylius packages to latest patches (sylius-standard's lock pins older versions)..."
    scdev exec app composer update --no-interaction --with-all-dependencies sylius/sylius sylius/sylius-standard
    @echo ""
    @echo "Waiting for MySQL to accept connections..."
    scdev exec app sh -c "until nc -z db 3306 2>/dev/null; do sleep 1; done"
    @echo ""
    @echo "Installing Sylius (database, schema, fixtures, admin user)..."
    scdev exec app php bin/console sylius:install --no-interaction
    @echo ""
    @echo "Installing npm dependencies and building frontend assets..."
    scdev exec app sh -c "npm install --no-audit --no-fund && npm run build"
    @echo ""
    @echo "Finalizing setup..."
    scdev exec app sh -c "grep -qxF '.setup-complete' .gitignore 2>/dev/null || echo '.setup-complete' >> .gitignore; touch .setup-complete"
    @echo ""
    @echo "Setup complete! Sylius will start automatically."
    @echo "Default admin: sylius@example.com / sylius"
    @echo ""
    scdev info
