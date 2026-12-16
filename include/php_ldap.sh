#!/usr/bin/env bash
# PHP LDAP Extension Installer (Debian 13+)

Install_PHP_Ldap()
{
    echo "====== Installing PHP LDAP ======"
    Press_Start

    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}ldap.so"

    if "${PHP_Path}/bin/php" -m | grep -qi '^ldap$'; then
        Echo_Red "PHP module 'ldap' is already loaded."
        exit 0
    fi

    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get --no-install-recommends install -y libldap-dev libsasl2-dev

    Download_PHP_Src
    Tar_Cd "php-${Cur_PHP_Version}.tar.xz" "php-${Cur_PHP_Version}/ext/ldap"
    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config" --with-ldap --with-ldap-sasl
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "php-${Cur_PHP_Version}"

    cat >"${PHP_Path}/conf.d/009-ldap.ini" <<EOF
extension=ldap.so
EOF

    Restart_PHP
    if [ -s "${zend_ext}" ]; then
        Echo_Green "====== PHP LDAP installed successfully ======"
    else
        rm -f "${PHP_Path}/conf.d/009-ldap.ini"
        Echo_Red "PHP LDAP install failed!"
        exit 1
    fi
}

Uninstall_PHP_Ldap()
{
    echo "Uninstalling PHP LDAP..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/009-ldap.ini"
    Restart_PHP
    Echo_Green "Uninstall PHP LDAP completed."
}
