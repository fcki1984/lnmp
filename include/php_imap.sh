#!/usr/bin/env bash
# PHP IMAP Extension Installer via PECL (PHP 8.4+ removed ext/imap from core)

Install_PHP_Imap()
{
    echo "====== Installing PHP IMAP (PECL ${PHPImap_Ver}) ======"
    Press_Start

    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}imap.so"

    if "${PHP_Path}/bin/php" -m | grep -qi '^imap$'; then
        Echo_Red "PHP module 'imap' is already loaded."
        exit 0
    fi

    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get --no-install-recommends install -y libc-client-dev libkrb5-dev libssl-dev

    cd "${cur_dir}/src" || exit 1
    local url="https://pecl.php.net/get/${PHPImap_Ver}.tgz"
    Download_Files "${url}" "${PHPImap_Ver}.tgz" || exit 1
    Verify_Tarball "${PHPImap_Ver}.tgz" "${url}" || exit 1
    Tar_Cd "${PHPImap_Ver}.tgz" "${PHPImap_Ver}"

    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config" --with-imap --with-imap-ssl --with-kerberos
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "${cur_dir}/src/${PHPImap_Ver}"

    cat >"${PHP_Path}/conf.d/009-imap.ini" <<EOF
extension=imap.so
EOF

    Restart_PHP
    if [ -s "${zend_ext}" ]; then
        Echo_Green "====== PHP IMAP installed successfully ======"
    else
        rm -f "${PHP_Path}/conf.d/009-imap.ini"
        Echo_Red "PHP IMAP install failed!"
        exit 1
    fi
}

Uninstall_PHP_Imap()
{
    echo "Uninstalling PHP IMAP..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/009-imap.ini"
    Restart_PHP
    Echo_Green "Uninstall PHP IMAP completed."
}
