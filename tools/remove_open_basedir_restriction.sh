#!/usr/bin/env bash
# Remove open_basedir restriction for a website (Debian 13+ LNMP Edition)
set -euo pipefail

if [ "$(id -u)" != "0" ]; then
    echo "Error: You must be root to run this script!"
    exit 1
fi

read -r -p "Enter website root directory: " website_root
if [ ! -d "${website_root}" ]; then
    echo "Error: Directory '${website_root}' does not exist."
    exit 1
fi

if [ -f "${website_root}/.user.ini" ]; then
    chattr -i "${website_root}/.user.ini" 2>/dev/null || true
    rm -f "${website_root}/.user.ini"
fi

if [ -f /usr/local/nginx/conf/fastcgi.conf ]; then
    sed -i 's/^fastcgi_param PHP_ADMIN_VALUE/#fastcgi_param PHP_ADMIN_VALUE/g' /usr/local/nginx/conf/fastcgi.conf
fi

systemctl restart php-fpm.service
systemctl reload nginx.service
echo "open_basedir restriction removed."
