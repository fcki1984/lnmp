#!/usr/bin/env bash
# PHP Exif Extension Installer (Debian 13+)

Install_PHP_Exif()
{
    echo "====== Installing PHP Exif ======"
    Press_Start

    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}exif.so"

    if "${PHP_Path}/bin/php" -m | grep -qi '^exif$'; then
        Echo_Red "PHP module 'exif' is already loaded."
        exit 0
    fi

    Download_PHP_Src
    Tar_Cd "php-${Cur_PHP_Version}.tar.xz" "php-${Cur_PHP_Version}/ext/exif"
    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config"
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "php-${Cur_PHP_Version}"

    cat >"${PHP_Path}/conf.d/009-exif.ini" <<EOF
extension=exif.so
EOF

    Restart_PHP
    if [ -s "${zend_ext}" ]; then
        Echo_Green "====== PHP Exif installed successfully ======"
    else
        rm -f "${PHP_Path}/conf.d/009-exif.ini"
        Echo_Red "PHP Exif install failed!"
        exit 1
    fi
}

Uninstall_PHP_Exif()
{
    echo "Uninstalling PHP Exif..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/009-exif.ini"
    Restart_PHP
    Echo_Green "Uninstall PHP Exif completed."
}
