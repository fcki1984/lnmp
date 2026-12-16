#!/usr/bin/env bash
# Remove restricted functions from php-fpm.conf / php.ini (Debian 13+ LNMP Edition)
set -euo pipefail

if [ "$(id -u)" != "0" ]; then
    echo "Error: You must be root to run this script!"
    exit 1
fi

PHP_FPM_CONF="${1:-/usr/local/php/etc/php-fpm.conf}"
PHP_INI="${2:-/usr/local/php/etc/php.ini}"

echo "1: Clear all disable_functions"
echo "2: Allow exec"
echo "3: Allow proc_open"
read -r -p "Enter your choice (1, 2 or 3): " choice

update_file()
{
    local f="$1"
    [ -f "${f}" ] || return 0
    case "${choice}" in
        1)
            sed -i 's#^php_admin_value\[disable_functions\] =.*#php_admin_value[disable_functions] =#' "${f}"
            sed -i 's#^disable_functions =.*#disable_functions =#' "${f}"
            ;;
        2)
            sed -i '/disable_functions/ s/,exec//g; /disable_functions/ s/exec,//g; /disable_functions/ s/= exec$/=/' "${f}"
            ;;
        3)
            sed -i '/disable_functions/ s/,proc_open//g; /disable_functions/ s/proc_open,//g; /disable_functions/ s/= proc_open$/=/' "${f}"
            ;;
        *)
            echo "Invalid choice."
            exit 1
            ;;
    esac
}

update_file "${PHP_FPM_CONF}"
update_file "${PHP_INI}"

systemctl restart php-fpm.service
echo "Updated disable_functions and restarted php-fpm."
