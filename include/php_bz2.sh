#!/usr/bin/env bash
# PHP Bz2 Extension Installer (Debian 13+)

Install_PHP_Bz2()
{
    echo "====== Installing PHP Bz2 ======"
    Press_Start

    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}bz2.so"

    if "${PHP_Path}/bin/php" -m | grep -qi '^bz2$'; then
        Echo_Red "PHP module 'bz2' is already loaded."
        exit 0
    fi

    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get --no-install-recommends install -y libbz2-dev

    Download_PHP_Src
    Tar_Cd "php-${Cur_PHP_Version}.tar.xz" "php-${Cur_PHP_Version}/ext/bz2"
    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config"
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "php-${Cur_PHP_Version}"

    cat >"${PHP_Path}/conf.d/009-bz2.ini" <<EOF
extension=bz2.so
EOF

    Restart_PHP
    if [ -s "${zend_ext}" ]; then
        Echo_Green "====== PHP Bz2 installed successfully ======"
    else
        rm -f "${PHP_Path}/conf.d/009-bz2.ini"
        Echo_Red "PHP Bz2 install failed!"
        exit 1
    fi
}

Uninstall_PHP_Bz2()
{
    echo "Uninstalling PHP Bz2..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/009-bz2.ini"
    Restart_PHP
    Echo_Green "Uninstall PHP Bz2 completed."
}
