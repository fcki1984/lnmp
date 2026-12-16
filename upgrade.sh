#!/usr/bin/env bash
set -uo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

cur_dir="$(cd "$(dirname "$0")" && pwd)"
action="${1:-}"
Upgrade_Date="$(date +"%Y%m%d%H%M%S")"

# shellcheck source=/dev/null
. "${cur_dir}/lnmp.conf"
# shellcheck source=/dev/null
. "${cur_dir}/include/version.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/main.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/init.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/nginx.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/mysql.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/upgrade_nginx.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/upgrade_php.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/upgrade_mysql.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/upgrade_phpmyadmin.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/upgrade_mphp.sh"

Check_Debian_Env
Check_LNMPConf

Display_Upgrade_Menu()
{
    echo "1: Upgrade Nginx"
    echo "2: Upgrade MySQL (8.4 LTS / 9.7 LTS)"
    echo "3: Upgrade Main PHP (8.4 / 8.5 / 8.6)"
    echo "4: Upgrade Multiple PHP (8.4 / 8.5 / 8.6)"
    echo "5: Upgrade phpMyAdmin"
    echo "exit: Exit"
    echo "###################################################"
    read -r -p "Enter your choice (1-5 or exit): " action
}

clear
echo "+-----------------------------------------------------------------------+"
echo "|          Upgrade Script for LNMP ${LNMP_Ver} (Debian 13+)             |"
echo "+-----------------------------------------------------------------------+"

if [ -z "${action}" ]; then
    Display_Upgrade_Menu
fi

case "${action}" in
    1|[nN][gG][iI][nN][xX])
        Upgrade_Nginx 2>&1 | tee "/root/upgrade_nginx_${Upgrade_Date}.log"
        exit "${PIPESTATUS[0]}"
        ;;
    2|[mM][yY][sS][qQ][lL])
        Upgrade_MySQL 2>&1 | tee "/root/upgrade_mysql_${Upgrade_Date}.log"
        exit "${PIPESTATUS[0]}"
        ;;
    3|[pP][hH][pP])
        Upgrade_PHP 2>&1 | tee "/root/upgrade_php_${Upgrade_Date}.log"
        exit "${PIPESTATUS[0]}"
        ;;
    4|[mM][pP][hH][pP])
        Upgrade_Multiplephp 2>&1 | tee "/root/upgrade_mphp_${Upgrade_Date}.log"
        exit "${PIPESTATUS[0]}"
        ;;
    5|[pP][hH][pP][mM][yY][aA][dD][mM][iI][nN])
        Upgrade_phpMyAdmin 2>&1 | tee "/root/upgrade_phpmyadmin_${Upgrade_Date}.log"
        exit "${PIPESTATUS[0]}"
        ;;
    [eE][xX][iI][tT])
        exit 0
        ;;
    *)
        echo "Usage: $0 {nginx|mysql|php|mphp|phpmyadmin}"
        exit 1
        ;;
esac
