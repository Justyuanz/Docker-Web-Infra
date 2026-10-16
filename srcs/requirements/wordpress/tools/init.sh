#!/bin/sh

# Stop if an important command fails
set -e

# WordPress files live here
cd /var/www/html

echo "Waiting for MariaDB..."
attempt=0

until mariadb \
    --connect-timeout=2 \
    -h mariadb \
    -u"$MYSQL_USER" \
    -p"$MYSQL_PASSWORD" \
    "$MYSQL_DATABASE" \
    -e 'SELECT 1' >/dev/null 2>&1
do
    attempt=$((attempt + 1))
    if [ "$attempt" -ge 30 ]; then
        echo "MariaDB unavailable after 30 attempts" >&2
        exit 1
    fi
    sleep 2
done

echo "MariaDB is ready."

# Install the WordPress files baked into the image only if the volume is empty.
# This keeps container startup independent from external network access.
if [ ! -f wp-load.php ]; then
    echo "Installing WordPress files..."
    cp -a /usr/src/wordpress/. /var/www/html/
fi

# Create WordPress database config only if it does not exist
if [ ! -f wp-config.php ]; then
    echo "Creating wp-config.php..."

    wp config create \
        --dbname="$MYSQL_DATABASE" \
        --dbuser="$MYSQL_USER" \
        --dbpass="$MYSQL_PASSWORD" \
        --dbhost="mariadb:3306" \
        --allow-root
fi

# Install WordPress only if it is not already installed
if ! wp core is-installed --allow-root 2>/dev/null; then
    echo "Installing WordPress..."

    wp core install \
        --url="https://$DOMAIN_NAME" \
        --title="Inception" \
        --admin_user="$WP_ADMIN_USER" \
        --admin_password="$WP_ADMIN_PASSWORD" \
        --admin_email="$WP_ADMIN_EMAIL" \
        --skip-email \
        --allow-root

    echo "Creating normal WordPress user..."
fi

# Create normal WordPress user only if it does not already exist
if ! wp user get "$WP_USER" --allow-root >/dev/null 2>&1; then
    echo "Creating normal WordPress user..."

    wp user create "$WP_USER" "$WP_USER_EMAIL" \
        --role=author \
        --user_pass="$WP_USER_PASSWORD" \
        --allow-root
fi

# Let PHP-FPM's user own the WordPress files
chown -R www-data:www-data /var/www/html

# Start the real service in foreground
echo "Starting PHP-FPM..."

exec php-fpm8.2 -F
