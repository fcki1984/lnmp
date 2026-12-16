#!/usr/bin/env bash
# Swoole PHP Extension Installer (Debian 13+, PHP 8.4/8.5/8.6)

Install_PHP_Swoole()
{
    echo "====== Installing PHP Swoole (${PHPSwoole_Ver}) ======"
    Press_Start

    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}swoole.so"

    if "${PHP_Path}/bin/php" -m | grep -qi '^swoole$'; then
        Echo_Red "PHP module 'swoole' is already loaded."
        exit 0
    fi

    cd "${cur_dir}/src" || exit 1
    local url="https://pecl.php.net/get/${PHPSwoole_Ver}.tgz"
    Download_Files "${url}" "${PHPSwoole_Ver}.tgz" || exit 1
    Verify_Tarball "${PHPSwoole_Ver}.tgz" "${url}" || exit 1
    Tar_Cd "${PHPSwoole_Ver}.tgz" "${PHPSwoole_Ver}"

    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config" --enable-openssl --enable-http2 --enable-swoole-json --enable-swoole-curl
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "${cur_dir}/src/${PHPSwoole_Ver}"

    cat >"${PHP_Path}/conf.d/009-swoole.ini" <<EOF
extension=swoole.so
EOF

    Restart_PHP
    if [ -s "${zend_ext}" ]; then
        Echo_Green "====== PHP Swoole installed successfully ======"
    else
        rm -f "${PHP_Path}/conf.d/009-swoole.ini"
        Echo_Red "PHP Swoole install failed!"
        exit 1
    fi
}

Uninstall_PHP_Swoole()
{
    echo "Uninstalling PHP Swoole..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/009-swoole.ini"
    Restart_PHP
    Echo_Green "Uninstall PHP Swoole completed."
}
