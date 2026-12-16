#!/usr/bin/env bash
set -uo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

cur_dir="$(cd "$(dirname "$0")" && pwd)"
action="${1:-}"
action2="${2:-}"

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
. "${cur_dir}/include/memcached.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/opcache.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/redis.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/imageMagick.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/apcu.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php_exif.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php_fileinfo.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php_ldap.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php_bz2.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php_sodium.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php_imap.sh"
# shellcheck source=/dev/null
. "${cur_dir}/include/php_swoole.sh"

Check_Debian_Env
Check_LNMPConf

Display_Addons_Menu()
{
    echo "##### Cache / Optimizer #####"
    echo "  1: Redis (Server + phpredis)"
    echo "  2: Memcached (Server + php-memcached / php-memcache)"
    echo "  3: OPcache (Configure / Tune)"
    echo "  4: APCu"
    echo "##### Image Processing #####"
    echo "  5: ImageMagick 7 + Imagick (WebP / AVIF / HEIC)"
    echo "##### PHP Extensions #####"
    echo "  6: Swoole"
    echo "  7: Exif"
    echo "  8: Fileinfo"
    echo "  9: LDAP"
    echo " 10: Bz2"
    echo " 11: Sodium"
    echo " 12: IMAP (PECL)"
    echo "#################################################"
    echo " exit: Exit"
    echo "#################################################"
    read -r -p "Enter your choice (1-12 or exit): " action2
}

Restart_PHP()
{
    echo "Restarting ${PHPFPM_Service}..."
    systemctl restart "${PHPFPM_Service}.service"
}

Select_PHP()
{
    if [ "${action2}" = "exit" ]; then
        exit 0
    fi

    local has_mphp=0
    for short in 8.4 8.5 8.6; do
        if [ -x "/usr/local/php${short}/sbin/php-fpm" ]; then
            has_mphp=1
            break
        fi
    done

    if [ "${has_mphp}" -eq 0 ]; then
        PHP_Path='/usr/local/php'
        PHPFPM_Service='php-fpm'
        return 0
    fi

    echo "Multiple PHP versions found, please select target PHP:"
    local cur_main_ver
    cur_main_ver="$(/usr/local/php/bin/php-config --version 2>/dev/null || echo 'not installed')"
    Echo_Green "  1: Default Main PHP (${cur_main_ver}) [/usr/local/php]"
    local idx=2
    for short in 8.4 8.5 8.6; do
        if [ -x "/usr/local/php${short}/sbin/php-fpm" ]; then
            local mver
            mver="$("/usr/local/php${short}/bin/php-config" --version)"
            Echo_Green "  ${idx}: PHP ${short} (${mver}) [/usr/local/php${short}]"
        fi
        idx=$((idx + 1))
    done

    read -r -p "Enter your choice (1-4, default 1): " php_select
    case "${php_select}" in
        2)
            PHP_Path='/usr/local/php8.4'
            PHPFPM_Service='php-fpm8.4'
            ;;
        3)
            PHP_Path='/usr/local/php8.5'
            PHPFPM_Service='php-fpm8.5'
            ;;
        4)
            PHP_Path='/usr/local/php8.6'
            PHPFPM_Service='php-fpm8.6'
            ;;
        *)
            PHP_Path='/usr/local/php'
            PHPFPM_Service='php-fpm'
            ;;
    esac

    if [ ! -x "${PHP_Path}/bin/php-config" ]; then
        Echo_Red "Error: Selected PHP (${PHP_Path}) is not installed."
        exit 1
    fi
}

Addons_Get_PHP_Ext_Dir()
{
    Cur_PHP_Version="$("${PHP_Path}/bin/php-config" --version)"
    zend_ext_dir="$("${PHP_Path}/bin/php-config" --extension-dir)/"
}

Download_PHP_Src()
{
    cd "${cur_dir}/src" || exit 1
    Download_PHP_Tarball "php-${Cur_PHP_Version}" || exit 1
}

clear
echo "+-----------------------------------------------------------------------+"
echo "|            Addons Script for LNMP ${LNMP_Ver} (Debian 13+)            |"
echo "+-----------------------------------------------------------------------+"

if [ -z "${action}" ] || [ -z "${action2}" ]; then
    action='install'
    Display_Addons_Menu
fi

Select_PHP

case "${action}" in
    install)
        case "${action2}" in
            1|[rR]edis)
                Install_Redis
                ;;
            2|[mM]emcached)
                Install_Memcached
                ;;
            3|opcache)
                Install_Opcache
                ;;
            4|apcu)
                Install_Apcu
                ;;
            5|image[mM]agick)
                Install_ImageMagic
                ;;
            6|[sS]woole)
                Install_PHP_Swoole
                ;;
            7|[eE]xif)
                Install_PHP_Exif
                ;;
            8|[fF]ileinfo)
                Install_PHP_Fileinfo
                ;;
            9|[lL]dap)
                Install_PHP_Ldap
                ;;
            10|[bB]z2)
                Install_PHP_Bz2
                ;;
            11|[sS]odium)
                Install_PHP_Sodium
                ;;
            12|[iI]map)
                Install_PHP_Imap
                ;;
            [eE][xX][iI][tT])
                exit 0
                ;;
            *)
                echo "Usage: $0 install {redis|memcached|opcache|apcu|imagemagick|swoole|exif|fileinfo|ldap|bz2|sodium|imap}"
                exit 1
                ;;
        esac
        ;;
    uninstall)
        case "${action2}" in
            [rR]edis)
                Uninstall_Redis
                ;;
            [mM]emcached)
                Uninstall_Memcached
                ;;
            opcache)
                Uninstall_Opcache
                ;;
            apcu)
                Uninstall_Apcu
                ;;
            image[mM]agick)
                Uninstall_ImageMagick
                ;;
            [sS]woole)
                Uninstall_PHP_Swoole
                ;;
            [eE]xif)
                Uninstall_PHP_Exif
                ;;
            [fF]ileinfo)
                Uninstall_PHP_Fileinfo
                ;;
            [lL]dap)
                Uninstall_PHP_Ldap
                ;;
            [bB]z2)
                Uninstall_PHP_Bz2
                ;;
            [sS]odium)
                Uninstall_PHP_Sodium
                ;;
            [iI]map)
                Uninstall_PHP_Imap
                ;;
            *)
                echo "Usage: $0 uninstall {redis|memcached|opcache|apcu|imagemagick|swoole|exif|fileinfo|ldap|bz2|sodium|imap}"
                exit 1
                ;;
        esac
        ;;
    [eE][xX][iI][tT])
        exit 0
        ;;
    *)
        echo "Usage: $0 {install|uninstall} {redis|memcached|opcache|apcu|imagemagick|swoole|exif|fileinfo|ldap|bz2|sodium|imap}"
        exit 1
        ;;
esac
