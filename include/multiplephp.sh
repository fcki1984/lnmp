#!/usr/bin/env bash
# Multiple PHP (8.4 / 8.5 / 8.6) Installer (Debian 13+, Native Systemd)

Install_Multiplephp()
{
    clear
    echo "+-----------------------------------------------------------------------+"
    echo "|         Install Multiple PHP (8.4 / 8.5 / 8.6) for Debian 13+         |"
    echo "+-----------------------------------------------------------------------+"

    if [ ! -x /usr/local/nginx/sbin/nginx ]; then
        Echo_Red "Error: Nginx must be installed first."
        exit 1
    fi

    echo "Select additional PHP version to install:"
    echo "  1: PHP 8.4 (${Php_84_Ver}) -> /usr/local/php8.4"
    echo "  2: PHP 8.5 (${Php_85_Ver}) -> /usr/local/php8.5"
    echo "  3: PHP 8.6 (${Php_86_Ver}) -> /usr/local/php8.6"
    read -r -p "Enter your choice (1, 2 or 3): " mphp_select

    local target_ver target_short
    case "${mphp_select}" in
        1)
            target_ver="${Php_84_Ver}"
            target_short="8.4"
            ;;
        2)
            target_ver="${Php_85_Ver}"
            target_short="8.5"
            ;;
        3)
            target_ver="${Php_86_Ver}"
            target_short="8.6"
            ;;
        *)
            Echo_Red "Invalid selection."
            exit 1
            ;;
    esac

    local target_prefix="/usr/local/php${target_short}"
    local target_sock="/tmp/php-cgi${target_short}.sock"
    local target_service="php-fpm${target_short}"

    if [ -x "${target_prefix}/sbin/php-fpm" ]; then
        Echo_Red "PHP ${target_short} is already installed at ${target_prefix}."
        exit 1
    fi

    Press_Install
    Deb_Dependent
    Deb_Lib_Opt

    cd "${cur_dir}/src" || exit 1
    Download_PHP_Tarball "${target_ver}" || exit 1

    Compile_And_Install_PHP "${target_ver}" "${target_prefix}" "${target_sock}" "${target_service}" "n" || exit 1
    LNMP_PHP_Opt "${target_prefix}/etc/php-fpm.conf"

    cp "${cur_dir}/conf/enable-php${target_short}.conf" "/usr/local/nginx/conf/enable-php${target_short}.conf"
    rm -rf "${cur_dir}/src/${target_ver}"

    StartUp "${target_service}"
    StartOrStop start "${target_service}"

    if [ -x "${target_prefix}/sbin/php-fpm" ]; then
        Echo_Green "PHP ${target_short} (${target_ver}) installed successfully!"
        echo "  Prefix:  ${target_prefix}"
        echo "  Socket:  ${target_sock}"
        echo "  Service: systemctl status ${target_service}"
        echo "  Nginx:   include enable-php${target_short}.conf;"
    else
        Echo_Red "Error: PHP ${target_short} installation failed."
        exit 1
    fi
}
