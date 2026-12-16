#!/usr/bin/env bash
# Remove restricted functions from php.ini (Debian 13+ LNMP Edition)
set -euo pipefail

if [ "$(id -u)" != "0" ]; then
    echo "Error: You must be root to run this script!"
    exit 1
fi

PHP_INI="${1:-/usr/local/php/etc/php.ini}"
if [ ! -f "${PHP_INI}" ]; then
    echo "Error: php.ini not found at ${PHP_INI}"
    exit 1
fi

echo "1: Clear all disable_functions"
echo "2: Allow exec"
echo "3: Allow proc_open"
read -r -p "Enter your choice (1, 2 or 3): " choice

case "${choice}" in
    1) sed -i 's/^disable_functions =.*/disable_functions =/' "${PHP_INI}" ;;
    2) sed -i 's/,exec//g; s/exec,//g' "${PHP_INI}" ;;
    3) sed -i 's/,proc_open//g; s/proc_open,//g' "${PHP_INI}" ;;
    *) echo "Invalid choice."; exit 1 ;;
esac

systemctl restart php-fpm.service
echo "Updated ${PHP_INI} and restarted php-fpm."
