#!/usr/bin/env bash
# Install & configure official Debian 13 Fail2ban with systemd/journald backend
set -euo pipefail

if [ "$(id -u)" != "0" ]; then
    echo "Error: You must be root to run this script."
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get --no-install-recommends install -y fail2ban

cat >/etc/fail2ban/jail.local <<EOF
[DEFAULT]
backend = systemd
bantime = 1h
findtime = 10m
maxretry = 5

[sshd]
enabled = true
port = ssh
EOF

systemctl enable --now fail2ban.service
systemctl status --no-pager fail2ban.service
echo "Fail2ban installed and enabled via official Debian APT."
