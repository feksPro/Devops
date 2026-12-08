#!/bin/bash
sudo yum install epel-release -y
sudo yum update -y
sudo yum install wget -y
cd /tmp/
dnf -y install centos-release-rabbitmq-38
 dnf --enablerepo=centos-rabbitmq-38 -y install rabbitmq-server
 systemctl enable --now rabbitmq-server
sudo systemctl start rabbitmq-server
sudo systemctl enable rabbitmq-server
sudo systemctl status rabbitmq-server
# guest reste limite a localhost ; le compte applicatif n'est pas administrateur
rm -f /etc/rabbitmq/rabbitmq.config
rabbitmqctl -q list_users | awk '{print $1}' | grep -qx test || sudo rabbitmqctl add_user test test
sudo rabbitmqctl set_user_tags test
rabbitmqctl set_permissions -p / test ".*" ".*" ".*"
sudo systemctl restart rabbitmq-server
