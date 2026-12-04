#!/bin/bash
# Provisioning de la VM WordPress (Ubuntu 22.04 : Apache, PHP, MySQL, WordPress).
# Execute en root par Vagrant. Rejouable avec 'vagrant provision'.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y apache2 \
                ghostscript \
                libapache2-mod-php \
                mysql-server \
                php \
                php-bcmath \
                php-curl \
                php-imagick \
                php-intl \
                php-mbstring \
                php-mysql \
                php-xml \
                php-zip

mkdir -p /srv/www
chown www-data: /srv/www
if [ ! -f /srv/www/wordpress/wp-load.php ]; then
  curl -fsSL https://wordpress.org/latest.tar.gz | sudo -u www-data tar zx -C /srv/www
fi

cat > /etc/apache2/sites-available/wordpress.conf << 'CONF'
<VirtualHost *:80>
        DocumentRoot /srv/www/wordpress
        <Directory /srv/www/wordpress>
            Options FollowSymLinks
            AllowOverride Limit Options FileInfo
            DirectoryIndex index.php
            Require all granted
        </Directory>
        <Directory /srv/www/wordpress/wp-content>
            Options FollowSymLinks
            Require all granted
        </Directory>
</VirtualHost>
CONF

a2ensite wordpress
a2enmod rewrite
a2dissite 000-default

# Mot de passe de la base genere aleatoirement (rien en clair dans ce fichier),
# conserve dans /root/wordpress-db-password.txt (root uniquement) et reutilise ensuite.
PASSFILE=/root/wordpress-db-password.txt
if [ ! -s "$PASSFILE" ]; then
  ( umask 077; openssl rand -hex 16 > "$PASSFILE" )
fi
DBPASS=$(cat "$PASSFILE")

mysql -u root <<SQL
CREATE DATABASE IF NOT EXISTS wordpress;
CREATE USER IF NOT EXISTS wordpress@localhost IDENTIFIED BY '$DBPASS';
ALTER USER wordpress@localhost IDENTIFIED BY '$DBPASS';
GRANT SELECT,INSERT,UPDATE,DELETE,CREATE,DROP,ALTER ON wordpress.* TO wordpress@localhost;
SQL

CONFIG=/srv/www/wordpress/wp-config.php
if [ ! -f "$CONFIG" ]; then
  sed -e 's/database_name_here/wordpress/' \
      -e 's/username_here/wordpress/' \
      -e "s/password_here/$DBPASS/" \
      /srv/www/wordpress/wp-config-sample.php > "$CONFIG.tmp"
  chown www-data: "$CONFIG.tmp"
  mv "$CONFIG.tmp" "$CONFIG"
fi

# Cles de securite WordPress uniques (remplacent les "put your unique phrase here").
# On ne modifie wp-config.php que si l'API a bien renvoye les 8 cles.
if grep -q 'put your unique phrase here' "$CONFIG"; then
  curl -fsS https://api.wordpress.org/secret-key/1.1/salt/ > /tmp/wp-salts.txt || true
  if [ "$(grep -c '^define' /tmp/wp-salts.txt)" -eq 8 ]; then
    chmod 644 /tmp/wp-salts.txt
    sudo -u www-data sed -i '/put your unique phrase here/d' "$CONFIG"
    sudo -u www-data sed -i '/DB_COLLATE/r /tmp/wp-salts.txt' "$CONFIG"
  else
    echo "ATTENTION: cles WordPress non recuperees, relancer 'vagrant provision'" >&2
  fi
  rm -f /tmp/wp-salts.txt
fi

systemctl restart mysql
systemctl restart apache2
