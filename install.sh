#!/usr/bin/env bash
set -uo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

cur_dir="$(cd "$(dirname "$0")" && pwd)"
Stack="${1:-lnmp}"

# shellcheck source=/dev/null
. "${cur_dir}/lnmp.conf"
# shellcheck source=/dev/null
. "${cur_dir}/include/version.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/main.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/init.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/mysql.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/nginx.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/end.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/only.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/multiplephp.sh"

Check_Debian_Env
Check_LNMPConf

if [ "${Stack}" = "lnmp" ]; then
    if [ -x /usr/local/bin/lnmp ] || [ -x /bin/lnmp ]; then
        Echo_Red "LNMP is already installed!"
        echo "If you want to reinstall LNMP, please BACKUP your data and run ./uninstall.sh first."
        exit 1
    fi
fi

clear
echo "+------------------------------------------------------------------------+"
echo "|         LNMP ${LNMP_Ver} for Debian 13+ (Source Build Edition)         |"
echo "+------------------------------------------------------------------------+"
echo "|     Nginx + MySQL (8.4 LTS / 9.7 LTS) + PHP (8.4 / 8.5 / 8.6)          |"
echo "+------------------------------------------------------------------------+"

Init_Install()
{
    Press_Install
    Print_APP_Ver
    Print_Sys_Info
    Check_Hosts
    Add_Swap
    Set_Timezone
    Deb_InstallNTP
    Deb_RemoveAMP
    Deb_Dependent
    Deb_Lib_Opt
    Check_Download

    if [ "${DBSelect}" != "0" ]; then
        Install_MySQL
        TempMycnf_Clean
        Clean_DB_Src_Dir
    fi
}

LNMP_Stack()
{
    Init_Install
    Install_PHP
    Clean_PHP_Src_Dir
    LNMP_PHP_Opt
    Install_Nginx
    Creat_PHP_Tools
    Add_LNMP_Startup
    Check_LNMP_Install
}

case "${Stack}" in
    lnmp)
        Display_Selection
        LNMP_Stack 2>&1 | tee /root/lnmp-install.log
        exit "${PIPESTATUS[0]}"
        ;;
    nginx)
        Install_Only_Nginx 2>&1 | tee /root/nginx-install.log
        exit "${PIPESTATUS[0]}"
        ;;
    db)
        Install_Only_Database 2>&1 | tee /root/mysql-install.log
        exit "${PIPESTATUS[0]}"
        ;;
    mphp)
        Install_Multiplephp 2>&1 | tee /root/mphp-install.log
        exit "${PIPESTATUS[0]}"
        ;;
    *)
        echo "Usage: $0 {lnmp|nginx|db|mphp}"
        exit 1
        ;;
esac
