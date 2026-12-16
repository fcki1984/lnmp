#!/usr/bin/env bash
# APCu PHP Extension Installer (Debian 13+, Nextcloud-ready)

Install_Apcu()
{
    echo "====== Installing APCu (${PHPApcu_Ver}) ======"
    Press_Start

    rm -f "${PHP_Path}/conf.d/009-apcu.ini"
    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}apcu.so"
    rm -f "${zend_ext}"

    cd "${cur_dir}/src" || exit 1
    local url="https://pecl.php.net/get/${PHPApcu_Ver}.tgz"
    Download_Files "${url}" "${PHPApcu_Ver}.tgz" || exit 1
    Verify_Tarball "${PHPApcu_Ver}.tgz" "${url}" || exit 1
    Tar_Cd "${PHPApcu_Ver}.tgz" "${PHPApcu_Ver}"

    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config"
    Make_Install

    cd "${cur_dir}/src" || exit 1
    rm -rf "${cur_dir}/src/${PHPApcu_Ver}"

    cat >"${PHP_Path}/conf.d/009-apcu.ini" <<EOF
[apcu]
extension=apcu.so
apc.enabled=1
apc.shm_size=64M
apc.enable_cli=1
EOF

    if [ -s "${zend_ext}" ]; then
        Restart_PHP
        Echo_Green "====== APCu installed successfully (apc.enable_cli=1 for Nextcloud) ======"
    else
        rm -f "${PHP_Path}/conf.d/009-apcu.ini"
        Echo_Red "APCu install failed!"
        exit 1
    fi
}

Uninstall_Apcu()
{
    echo "Uninstalling APCu..."
    Press_Start
    Addons_Get_PHP_Ext_Dir
    rm -f "${PHP_Path}/conf.d/009-apcu.ini" "${zend_ext_dir}apcu.so"
    Restart_PHP
    Echo_Green "Uninstall APCu completed."
}
