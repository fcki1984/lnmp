#!/usr/bin/env bash
# OPcache Configurator (Handles PHP 8.4 shared extension and PHP 8.5/8.6 built-in OPcache)

Install_Opcache()
{
    echo "====== Configuring Zend OPcache ======"
    Press_Start

    Addons_Get_PHP_Ext_Dir
    Write_PHP_Opcache_Ini "${PHP_Path}" "php-${Cur_PHP_Version}"

    Restart_PHP

    if "${PHP_Path}/bin/php" -m | grep -qi "Zend OPcache"; then
        Echo_Green "====== OPcache configured & active for PHP ${Cur_PHP_Version} ======"
    else
        Echo_Red "OPcache activation check failed!"
        exit 1
    fi
}

Uninstall_Opcache()
{
    echo "Disabling OPcache configuration..."
    Press_Start
    Addons_Get_PHP_Ext_Dir
    if PHP_Has_Builtin_Opcache "php-${Cur_PHP_Version}"; then
        cat >"${PHP_Path}/conf.d/004-opcache.ini" <<EOF
[opcache]
opcache.enable=0
opcache.enable_cli=0
EOF
    else
        rm -f "${PHP_Path}/conf.d/004-opcache.ini"
    fi
    Restart_PHP
    Echo_Green "OPcache disabled."
}
