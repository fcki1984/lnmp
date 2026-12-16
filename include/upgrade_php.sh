#!/usr/bin/env bash
# Main PHP (8.4 / 8.5 / 8.6) Upgrade Script (Debian 13+, Native Systemd)

Upgrade_PHP()
{
    if [ ! -x /usr/local/php/bin/php-config ]; then
        Echo_Red "Error: Main PHP is not installed at /usr/local/php."
        exit 1
    fi

    local cur_php_ver
    cur_php_ver="$(/usr/local/php/bin/php-config --version)"
    echo "Current Main PHP version: ${cur_php_ver}"
    echo "Supported versions: 8.4.x (${Php_84_Ver#php-}), 8.5.x (${Php_85_Ver#php-}), 8.6.x (${Php_86_Ver#php-})"
    echo "Check official releases at: https://www.php.net/downloads.php"

    read -r -p "Enter target PHP version (e.g. ${Php_84_Ver#php-}, ${Php_85_Ver#php-}, or ${Php_86_Ver#php-}): " php_version
    if ! [[ "${php_version}" =~ ^8\.[456]\.[0-9]+$ ]]; then
        Echo_Red "Error: Only PHP 8.4 / 8.5 / 8.6 versions are supported (got '${php_version}')."
        exit 1
    fi

    echo "Upgrading Main PHP: ${cur_php_ver} -> ${php_version}"
    Press_Start

    local target_ver="php-${php_version}"
    cd "${cur_dir}/src" || exit 1
    Download_PHP_Tarball "${target_ver}" || exit 1

    # Preserve existing php.ini / php-fpm.conf backup
    local backup_dir="/root/php_backup_${Upgrade_Date}"
    mkdir -p "${backup_dir}"
    cp -a /usr/local/php/etc "${backup_dir}/etc"
    cp -a /usr/local/php/conf.d "${backup_dir}/conf.d"

    systemctl stop php-fpm.service || true
    mv /usr/local/php "/usr/local/php.${Upgrade_Date}"

    if ! Compile_And_Install_PHP "${target_ver}" "/usr/local/php" "/tmp/php-cgi.sock" "php-fpm" "y"; then
        Echo_Red "Error: PHP build failed! Restoring previous /usr/local/php..."
        rm -rf /usr/local/php "${cur_dir}/src/${target_ver}"
        mv "/usr/local/php.${Upgrade_Date}" /usr/local/php
        systemctl start php-fpm.service || true
        exit 1
    fi
    LNMP_PHP_Opt "/usr/local/php/etc/php-fpm.conf"

    rm -rf "${cur_dir}/src/${target_ver}"

    StartUp php-fpm
    StartOrStop start php-fpm

    if [ -x /usr/local/php/sbin/php-fpm ] && systemctl is-active --quiet php-fpm.service; then
        Echo_Green "Main PHP upgraded successfully to $(/usr/local/php/bin/php -v | head -n 1)"
        Echo_Yellow "Previous PHP directory backed up to /usr/local/php.${Upgrade_Date} (configs in ${backup_dir})."
        Echo_Yellow "Note: If you installed PECL extensions (redis/imagick/apcu/swoole), re-run ./addons.sh to rebuild them for the new PHP ABI."
    else
        Echo_Red "Error: PHP upgrade failed! Restoring previous /usr/local/php..."
        rm -rf /usr/local/php
        mv "/usr/local/php.${Upgrade_Date}" /usr/local/php
        systemctl start php-fpm.service || true
        exit 1
    fi
}
