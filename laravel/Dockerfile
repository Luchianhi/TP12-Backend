# Dockerfile Laravel (étape 8)
# Base identique à la capture : php:8.2-fpm-alpine, git + unzip, composer install,
# php artisan migrate, php artisan serve sur 0.0.0.0:8000.
# Quatre ajustements pour que l'image se construise et démarre réellement :
#   1. pdo_mysql est installé (absent de l'image php officielle) ;
#   2. composer est copié depuis l'image officielle composer:2 (absent de php:8.2) ;
#   3. "php artisan migrate" est lancé au démarrage du conteneur (CMD) et non au build,
#      car MySQL n'est pas joignable pendant "docker compose build" ;
#   4. .env généré depuis .env.example (clé APP_KEY créée au build, hors dépôt Git).
FROM php:8.2-fpm-alpine
WORKDIR /var/www/html
RUN apk add --no-cache git unzip \
    && docker-php-ext-install pdo_mysql
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
COPY . .
# .env n'est ni versionné ni copié (.dockerignore) : il est créé depuis .env.example,
# avec une clé APP_KEY propre à l'image (aucun secret dans le dépôt Git).
RUN cp .env.example .env \
    && composer install --no-dev --optimize-autoloader --no-interaction --no-progress \
    && php artisan key:generate --force
EXPOSE 8000
CMD ["sh","-c","php artisan migrate --force && php artisan serve --host=0.0.0.0 --port=8000"]
