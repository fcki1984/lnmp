#!/usr/bin/env bash
set -uo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

cur_dir="$(cd "$(dirname "$0")" && pwd)"

# shellcheck source=/dev/null
. "${cur_dir}/lnmp.conf"
# shellcheck source=/dev/null
. "${cur_dir}/include/version.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/main.sh"

Check_Debian_Env
Check_LNMPConf
Check_DB

clear
echo "+------------------------------------------------------------------------+"
echo "|            Uninstall LNMP ${LNMP_Ver} (Debian 13+)                     |"
echo "+------------------------------------------------------------------------+"

Echo_Red "WARNING: Please backup your website files, Nginx configs, and MySQL databases before continuing!"
echo "The following directories and services will be removed:"
cat <<EOF
  /usr/local/nginx
  /usr/local/php (and /usr/local/php8.4 / 8.5 / 8.6 if installed)
  /usr/local/mysql (data dir ${MySQL_Data_Dir} will be moved to /root/databases_backup_*)
  /etc/my.cnf
  /etc/systemd/system/{nginx,mysql,php-fpm,php-fpm8.*}.service
  /usr/local/bin/lnmp /bin/lnmp
EOF

read -r -p "Type 'yes' to confirm uninstalling LNMP: " confirm
if [ "${confirm}" != "yes" ]; then
    echo "Uninstall cancelled."
    exit 0
fi

echo "Stopping LNMP services..."
systemctl stop nginx.service 2>/dev/null || true
systemctl stop php-fpm.service 2>/dev/null || true
for short in 8.4 8.5 8.6; do
    Remove_StartUp "php-fpm${short}"
    rm -rf "/usr/local/php${short}"
done
Remove_StartUp nginx
Remove_StartUp php-fpm

if [ "${DB_Name}" = "mysql" ]; then
    Remove_StartUp mysql
    if [ -d "${MySQL_Data_Dir}" ]; then
        backup_db="/root/databases_backup_$(date +"%Y%m%d%H%M%S")"
        echo "Backing up MySQL data directory to ${backup_db}..."
        mv "${MySQL_Data_Dir}" "${backup_db}"
    fi
    rm -rf /usr/local/mysql
    rm -f /etc/my.cnf /etc/ld.so.conf.d/mysql.conf
    rm -f /usr/bin/mysql /usr/bin/mysqldump /usr/bin/mysqladmin /usr/bin/mysqlcheck
fi

if [ -f "${Default_Website_Dir}/.user.ini" ]; then
    chattr -i "${Default_Website_Dir}/.user.ini" 2>/dev/null || true
fi

rm -rf /usr/local/nginx /usr/local/php
rm -f /usr/bin/nginx /usr/bin/php /usr/bin/phpize /usr/bin/pear /usr/bin/pecl /usr/bin/php-fpm
rm -f /usr/local/bin/lnmp /bin/lnmp
ldconfig

Echo_Green "LNMP uninstall completed."
