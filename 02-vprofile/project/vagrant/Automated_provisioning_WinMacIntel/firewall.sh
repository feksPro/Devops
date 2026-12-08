#!/bin/bash
# Autorise un port TCP depuis une seule adresse source.
# Usage : firewall.sh <ip_autorisee> <port>
set -euo pipefail
SOURCE_IP="$1"
PORT="$2"

rpm -q firewalld >/dev/null || dnf install -y firewalld
systemctl enable --now firewalld
# Retire une eventuelle ouverture a tout le monde : elle annulerait la restriction
firewall-cmd --permanent --remove-port="${PORT}/tcp"
firewall-cmd --permanent --add-rich-rule="rule family=\"ipv4\" source address=\"${SOURCE_IP}\" port port=\"${PORT}\" protocol=\"tcp\" accept"
firewall-cmd --reload
firewall-cmd --list-all
