#!/bin/bash
# Usage : memcache.sh <ip_d_ecoute>
set -euo pipefail
LISTEN_IP="$1"

dnf install -y epel-release
dnf install -y memcached

# Ecoute sur le reseau prive uniquement, sans UDP
sed -i "s/^OPTIONS=.*/OPTIONS=\"-l ${LISTEN_IP} -U 0\"/" /etc/sysconfig/memcached

# Attendre que l'adresse soit disponible au demarrage
mkdir -p /etc/systemd/system/memcached.service.d
cat > /etc/systemd/system/memcached.service.d/override.conf <<'EOF'
[Unit]
Wants=network-online.target
After=network-online.target
EOF

systemctl daemon-reload
systemctl enable memcached
systemctl restart memcached
systemctl --no-pager status memcached
