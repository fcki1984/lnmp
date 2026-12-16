#!/usr/bin/env bash
# PHP Fileinfo Extension Installer (Debian 13+)

Install_PHP_Fileinfo()
{
    echo "====== Installing PHP Fileinfo ======"
    Press_Start

    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}fileinfo.so"

    if "${PHP_Path}/bin/php" -m | grep -qi '^fileinfo$'; then
        Echo_Red "PHP module 'fileinfo' is already loaded."
        exit 0
    fi

    Download_PHP_Src
    Tar_Cd "php-${Cur_PHP_Version}.tar.xz" "php-${Cur_PHP_Version}/ext/fileinfo"
    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config"
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "php-${Cur_PHP_Version}"

    cat >"${PHP_Path}/conf.d/009-fileinfo.ini" <<EOF
extension=fileinfo.so
EOF

    Restart_PHP
    if [ -s "${zend_ext}" ]; then
        Echo_Green "====== PHP Fileinfo installed successfully ======"
    else
        rm -f "${PHP_Path}/conf.d/009-fileinfo.ini"
        Echo_Red "PHP Fileinfo install failed!"
        exit 1
    fi
}

Uninstall_PHP_Fileinfo()
{
    echo "Uninstalling PHP Fileinfo..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/009-fileinfo.ini"
    Restart_PHP
    Echo_Green "Uninstall PHP Fileinfo completed."
}
