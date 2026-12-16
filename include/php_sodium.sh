#!/usr/bin/env bash
# PHP Sodium Extension Installer (Debian 13+)

Install_PHP_Sodium()
{
    echo "====== Installing PHP Sodium ======"
    Press_Start

    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}sodium.so"

    if "${PHP_Path}/bin/php" -m | grep -qi '^sodium$'; then
        Echo_Red "PHP module 'sodium' is already loaded."
        exit 0
    fi

    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get --no-install-recommends install -y libsodium-dev

    Download_PHP_Src
    Tar_Cd "php-${Cur_PHP_Version}.tar.xz" "php-${Cur_PHP_Version}/ext/sodium"
    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config"
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "php-${Cur_PHP_Version}"

    cat >"${PHP_Path}/conf.d/009-sodium.ini" <<EOF
extension=sodium.so
EOF

    Restart_PHP
    if [ -s "${zend_ext}" ]; then
        Echo_Green "====== PHP Sodium installed successfully ======"
    else
        rm -f "${PHP_Path}/conf.d/009-sodium.ini"
        Echo_Red "PHP Sodium install failed!"
        exit 1
    fi
}

Uninstall_PHP_Sodium()
{
    echo "Uninstalling PHP Sodium..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/009-sodium.ini"
    Restart_PHP
    Echo_Green "Uninstall PHP Sodium completed."
}
