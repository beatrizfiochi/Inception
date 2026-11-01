#!/bin/bash
set -e

WP_DB_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(cat /run/secrets/wp_admin_password)
WP_USER_PASSWORD=$(cat /run/secrets/wp_user_password)

if [ ! -f wp-load.php ]; then
    echo "downloading wordpress"
    wp core download --allow-root
fi

if [ ! -f wp-config.php ]; then
    echo "creating wp-config.php"
    wp config create --allow-root \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${WP_DB_PASSWORD}" \
        --dbhost=mariadb
fi

if ! wp core is-installed --allow-root 2>/dev/null; then
    echo "installing wordpress"
    wp core install --allow-root \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email
    wp user create --allow-root \
        "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}"
fi

chown -R www-data:www-data /var/www/html

exec php-fpm8.2 -F
