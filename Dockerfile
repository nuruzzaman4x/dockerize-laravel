FROM php:8.3-fpm-alpine

ARG user=laravel
ARG uid=1000

# Install dependencies and extensions
RUN apk update && apk add --no-cache bash curl git unzip zip libpng-dev libxml2-dev libzip-dev shadow nodejs npm oniguruma-dev \
    && docker-php-ext-install pdo pdo_mysql mbstring xml gd zip bcmath \
    && rm -rf /var/cache/apk/*

# Install Composer
COPY --from=composer:latest /usr/bin/composer /usr/local/bin/composer

# Create non-root user
RUN useradd -G www-data,root -u $uid -d /home/$user $user \
    && mkdir -p /home/$user/.composer \
    && chown -R $user:$user /home/$user

WORKDIR /var/www

# Copy project files
COPY . /var/www

# Ensure storage and cache directories exist and set permissions/ownership
RUN mkdir -p storage bootstrap/cache \
    && chown -R $user:$user /var/www \
    && chmod -R 775 storage bootstrap/cache

# Switch to non-root user for Composer install
USER $user

# Run composer install
RUN composer install --no-dev --optimize-autoloader

# Switch back to root to copy and set executable permission for system files
USER root

# Copy entrypoint script and make it executable
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh


EXPOSE 9000
# Define the entrypoint script
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
# Define the default command (which entrypoint runs)
CMD ["php-fpm"]





###### second docker file for test done #########
# Base Image
FROM php:8.3-fpm-alpine

ARG user=laravel
ARG uid=1000

# ----------------------------------------------------
# 1. Install Dependencies & Extensions
# ----------------------------------------------------
RUN set -eux; \
    apk add --no-cache --virtual .build-deps \
        $PHPIZE_DEPS \
        libpng-dev \
        libxml2-dev \
        libzip-dev \
        oniguruma-dev \
        git \
        unzip \
        zip \
        libexif-dev; \
    \
    apk add --no-cache \
        bash \
        curl \
        shadow \
        libpng \
        libzip \
        libexif; \
    \
    docker-php-ext-install pdo pdo_mysql mbstring xml gd zip bcmath exif; \
    \
    apk del .build-deps; \
    rm -rf /var/cache/apk/*

# ----------------------------------------------------
# 2. Install Composer
# ----------------------------------------------------
COPY --from=composer:latest /usr/bin/composer /usr/local/bin/composer

# ----------------------------------------------------
# 3. Create Non-root user
# ----------------------------------------------------
RUN useradd -G www-data -u $uid -d /home/$user $user \
    && mkdir -p /home/$user/.composer \
    && chown -R $user:$user /home/$user

WORKDIR /var/www

USER $user

# ----------------------------------------------------
# 4. Copy **entire application code**
# ----------------------------------------------------
COPY --chown=$user:$user . .


# Composer MUST run as root, otherwise vendor cannot be created
USER root
RUN composer install --no-dev --optimize-autoloader --no-interaction --prefer-dist

# Fix permissions after vendor installation
RUN chown -R $user:$user /var/www

# Switch back to non-root user
USER $user


# ----------------------------------------------------
# 6. Folder Permissions
# ----------------------------------------------------
RUN mkdir -p storage bootstrap/cache \
    && chmod -R 775 storage bootstrap/cache

# ----------------------------------------------------
# 7. Expose & Start PHP-FPM
# ----------------------------------------------------
EXPOSE 9000
CMD ["php-fpm"]
