#!/bin/bash
# Serveur de base de donnees MySQL (db01). Rejouable.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y mysql-server

# MySQL n'ecoute que sur le reseau prive
printf '[mysqld]\nbind-address = %s\n' "$DB_IP" > /etc/mysql/mysql.conf.d/zz-reseau.cnf
systemctl restart mysql

# Seul le serveur web est autorise a se connecter
mysql -u root <<SQL
CREATE DATABASE IF NOT EXISTS wordpress;
CREATE USER IF NOT EXISTS 'wordpress'@'$WEB_IP' IDENTIFIED BY '$DBPASS';
ALTER USER 'wordpress'@'$WEB_IP' IDENTIFIED BY '$DBPASS';
GRANT SELECT,INSERT,UPDATE,DELETE,CREATE,DROP,ALTER ON wordpress.* TO 'wordpress'@'$WEB_IP';
SQL
