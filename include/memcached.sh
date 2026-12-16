#!/usr/bin/env bash
# Memcached Server & PHP Extension Installer (Debian 13+, System libmemcached-dev, Native Systemd)

Install_PHPMemcache()
{
    echo "Installing php-memcache (${PHP8Memcache_Ver})..."
    cd "${cur_dir}/src" || exit 1
    local url="https://pecl.php.net/get/${PHP8Memcache_Ver}.tgz"
    Download_Files "${url}" "${PHP8Memcache_Ver}.tgz" || exit 1
    Verify_Tarball "${PHP8Memcache_Ver}.tgz" "${url}" || exit 1
    Tar_Cd "${PHP8Memcache_Ver}.tgz" "${PHP8Memcache_Ver}"
    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config"
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "${cur_dir}/src/${PHP8Memcache_Ver}"
}

Install_PHPMemcached()
{
    echo "Installing php-memcached (${PHP8Memcached_Ver}) using Debian libmemcached-dev..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get --no-install-recommends install -y libmemcached-dev libsasl2-dev zlib1g-dev

    cd "${cur_dir}/src" || exit 1
    local url="https://pecl.php.net/get/${PHP8Memcached_Ver}.tgz"
    Download_Files "${url}" "${PHP8Memcached_Ver}.tgz" || exit 1
    Verify_Tarball "${PHP8Memcached_Ver}.tgz" "${url}" || exit 1
    Tar_Cd "${PHP8Memcached_Ver}.tgz" "${PHP8Memcached_Ver}"
    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config" --enable-memcached
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "${cur_dir}/src/${PHP8Memcached_Ver}"
}

Install_Memcached()
{
    echo "Choose Memcached PHP extension:"
    echo "  1: php-memcached (recommended, libmemcached)"
    echo "  2: php-memcache"
    read -r -p "Enter 1 or 2 (default 1): " ver
    ver="${ver:-1}"

    if [ "${ver}" = "2" ]; then
        PHP_ZTS="memcache.so"
    else
        ver="1"
        PHP_ZTS="memcached.so"
    fi

    echo "====== Installing Memcached (${Memcached_Ver} + ${PHP_ZTS}) ======"
    Press_Start

    rm -f "${PHP_Path}/conf.d/005-memcached.ini"
    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}${PHP_ZTS}"
    rm -f "${zend_ext}"

    cd "${cur_dir}/src" || exit 1
    if [ -x /usr/local/memcached/bin/memcached ]; then
        echo "Memcached server already exists at /usr/local/memcached."
    else
        local url="https://www.memcached.org/files/${Memcached_Ver}.tar.gz"
        Download_Files "${url}" "${Memcached_Ver}.tar.gz" || exit 1
        Verify_Tarball "${Memcached_Ver}.tar.gz" "${url}" || exit 1
        Tar_Cd "${Memcached_Ver}.tar.gz" "${Memcached_Ver}"
        ./configure --prefix=/usr/local/memcached
        Make_Install
        cd "${cur_dir}/src" || exit 1
        rm -rf "${cur_dir}/src/${Memcached_Ver}"

        ln -sf /usr/local/memcached/bin/memcached /usr/bin/memcached
        cp "${cur_dir}/systemd/memcached.service" /etc/systemd/system/memcached.service
        StartUp memcached
        StartOrStop start memcached
    fi

    if [ "${ver}" = "2" ]; then
        Install_PHPMemcache
    else
        Install_PHPMemcached
    fi

    cat >"${PHP_Path}/conf.d/005-memcached.ini" <<EOF
extension=${PHP_ZTS}
EOF

    Restart_PHP

    if [ -s "${zend_ext}" ] && [ -x /usr/local/memcached/bin/memcached ]; then
        Echo_Green "====== Memcached install completed ======"
    else
        rm -f "${PHP_Path}/conf.d/005-memcached.ini"
        Echo_Red "Memcached install failed!"
        exit 1
    fi
}

Uninstall_Memcached()
{
    echo "Uninstalling Memcached..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/005-memcached.ini"
    Restart_PHP
    Remove_StartUp memcached
    rm -rf /usr/local/memcached
    rm -f /usr/bin/memcached
    Echo_Green "Uninstall Memcached completed."
}
