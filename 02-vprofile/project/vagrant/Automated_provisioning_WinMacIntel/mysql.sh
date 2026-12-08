#!/bin/bash
DATABASE_PASS='admin123'
APP_IP="$1"
sudo yum update -y
sudo yum install epel-release -y
sudo yum install git zip unzip -y
sudo yum install mariadb-server -y


# starting & enabling mariadb-server
sudo systemctl start mariadb
sudo systemctl enable mariadb
#restore the dump file for the application
sudo mysqladmin -u root password "$DATABASE_PASS"
sudo mysql -u root -p"$DATABASE_PASS" -e "DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1')"
sudo mysql -u root -p"$DATABASE_PASS" -e "DELETE FROM mysql.user WHERE User=''"
sudo mysql -u root -p"$DATABASE_PASS" -e "DELETE FROM mysql.db WHERE Db='test' OR Db='test\_%'"
sudo mysql -u root -p"$DATABASE_PASS" -e "FLUSH PRIVILEGES"
sudo mysql -u root -p"$DATABASE_PASS" -e "CREATE DATABASE IF NOT EXISTS accounts"
sudo mysql -u root -p"$DATABASE_PASS" -e "grant all privileges on accounts.* TO 'admin'@'localhost' identified by 'admin123'"
# Le compte applicatif n'est utilisable que depuis app01
sudo mysql -u root -p"$DATABASE_PASS" -e "grant all privileges on accounts.* TO 'admin'@'${APP_IP}' identified by 'admin123'"
sudo mysql -u root -p"$DATABASE_PASS" -e "DROP USER IF EXISTS 'admin'@'%'"
# Import seulement si la base est vide, pour ne pas ecraser des donnees existantes
if [ -z "$(sudo mysql -u root -p"$DATABASE_PASS" -N -e 'SHOW TABLES' accounts)" ]; then
  sudo mysql -u root -p"$DATABASE_PASS" accounts < /tmp/db_backup.sql
fi
sudo mysql -u root -p"$DATABASE_PASS" -e "FLUSH PRIVILEGES"

# Restart mariadb-server
sudo systemctl restart mariadb
