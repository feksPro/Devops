#!/bin/bash
# Provisioning de la VM WordPress (Ubuntu 20.04 : Apache, PHP, MySQL, WordPress).
# Execute en root par Vagrant au premier 'vagrant up'. Non rejouable (CREATE DATABASE).

sudo apt update
sudo apt install -y apache2 \
                ghostscript \
                libapache2-mod-php \
                mysql-server \
                php \
                php-bcmath \
                php-curl \
                php-imagick \
                php-intl \
                php-json \
                php-mbstring \
                php-mysql \
                php-xml \
                php-zip

sudo mkdir -p /srv/www
sudo chown www-data: /srv/www
curl https://wordpress.org/latest.tar.gz | sudo -u www-data tar zx -C /srv/www

cat > /etc/apache2/sites-available/wordpress.conf << EOF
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
EOF

sudo a2ensite wordpress
sudo a2enmod rewrite
sudo a2dissite 000-default
sudo service apache2 reload

# Mot de passe de la base genere aleatoirement (rien en clair dans ce fichier).
# Il est ecrit dans wp-config.php et dans /root/wordpress-db-password.txt (root uniquement).
DBPASS=$(openssl rand -hex 16)
( umask 077; echo "$DBPASS" > /root/wordpress-db-password.txt )

mysql -u root -e 'CREATE DATABASE wordpress;'
mysql -u root -e "CREATE USER wordpress@localhost IDENTIFIED BY '$DBPASS';"
mysql -u root -e 'GRANT SELECT,INSERT,UPDATE,DELETE,CREATE,DROP,ALTER ON wordpress.* TO wordpress@localhost;'
mysql -u root -e 'FLUSH PRIVILEGES;'

sudo -u www-data cp /srv/www/wordpress/wp-config-sample.php /srv/www/wordpress/wp-config.php
sudo -u www-data sed -i 's/database_name_here/wordpress/' /srv/www/wordpress/wp-config.php
sudo -u www-data sed -i 's/username_here/wordpress/' /srv/www/wordpress/wp-config.php
sudo -u www-data sed -i "s/password_here/$DBPASS/" /srv/www/wordpress/wp-config.php

# Cles de securite WordPress uniques (remplacent les "put your unique phrase here").
# On ne modifie wp-config.php que si l'API a bien renvoye les 8 cles.
curl -s https://api.wordpress.org/secret-key/1.1/salt/ > /tmp/wp-salts.txt
if [ "$(grep -c '^define' /tmp/wp-salts.txt)" -eq 8 ]; then
  sudo -u www-data sed -i '/put your unique phrase here/d' /srv/www/wordpress/wp-config.php
  sudo -u www-data sed -i '/DB_COLLATE/r /tmp/wp-salts.txt' /srv/www/wordpress/wp-config.php
else
  echo "ATTENTION: cles WordPress non recuperees, cles par defaut conservees" >&2
fi
rm -f /tmp/wp-salts.txt

systemctl restart mysql
systemctl restart apache2
