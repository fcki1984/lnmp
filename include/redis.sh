#!/usr/bin/env bash
# Redis Server & phpredis Extension Installer (Debian 13+, Native Systemd)

Install_Redis()
{
    echo "====== Installing Redis (${Redis_Stable_Ver} + ${PHPRedis_Ver}) ======"
    Press_Start

    rm -f "${PHP_Path}/conf.d/007-redis.ini"
    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}redis.so"
    rm -f "${zend_ext}"

    cd "${cur_dir}/src" || exit 1
    if [ -x /usr/local/redis/bin/redis-server ]; then
        echo "Redis server already exists at /usr/local/redis."
    else
        local redis_url="https://download.redis.io/releases/${Redis_Stable_Ver}.tar.gz"
        Download_Files "${redis_url}" "${Redis_Stable_Ver}.tar.gz" || exit 1
        Verify_Tarball "${Redis_Stable_Ver}.tar.gz" "${redis_url}" || exit 1
        Tar_Cd "${Redis_Stable_Ver}.tar.gz" "${Redis_Stable_Ver}"

        make -j "${CPUCores}" BUILD_TLS=yes || make -j "${CPUCores}"
        make PREFIX=/usr/local/redis install

        getent group redis >/dev/null || groupadd -r redis
        id -u redis >/dev/null 2>&1 || useradd -r -s /usr/sbin/nologin -M -g redis redis

        mkdir -p /usr/local/redis/etc /usr/local/redis/var
        cp redis.conf /usr/local/redis/etc/redis.conf
        sed -i 's/^daemonize yes/daemonize no/' /usr/local/redis/etc/redis.conf
        sed -i 's/^pidfile .*/pidfile ""/' /usr/local/redis/etc/redis.conf
        sed -i 's/^bind .*/bind 127.0.0.1 -::1/' /usr/local/redis/etc/redis.conf
        sed -i 's#^dir .*#dir /usr/local/redis/var#' /usr/local/redis/etc/redis.conf
        chown -R redis:redis /usr/local/redis/etc /usr/local/redis/var

        ln -sf /usr/local/redis/bin/redis-cli /usr/local/bin/redis-cli
        ln -sf /usr/local/redis/bin/redis-server /usr/local/bin/redis-server

        cp "${cur_dir}/systemd/redis.service" /etc/systemd/system/redis.service
        StartUp redis
        StartOrStop start redis

        cd "${cur_dir}/src" || exit 1
        rm -rf "${cur_dir}/src/${Redis_Stable_Ver}"
    fi

    rm -rf "${cur_dir}/src/${PHPRedis_Ver}"
    local pecl_url="https://pecl.php.net/get/${PHPRedis_Ver}.tgz"
    Download_Files "${pecl_url}" "${PHPRedis_Ver}.tgz" || exit 1
    Verify_Tarball "${PHPRedis_Ver}.tgz" "${pecl_url}" || exit 1
    Tar_Cd "${PHPRedis_Ver}.tgz" "${PHPRedis_Ver}"

    Prepare_PHP_Ext_Build
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config"
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "${cur_dir}/src/${PHPRedis_Ver}"

    cat >"${PHP_Path}/conf.d/007-redis.ini" <<EOF
extension=redis.so
EOF

    Restart_PHP

    if [ -s "${zend_ext}" ] && [ -x /usr/local/redis/bin/redis-server ]; then
        Echo_Green "====== Redis & phpredis install completed ======"
    else
        rm -f "${PHP_Path}/conf.d/007-redis.ini"
        Echo_Red "Redis install failed!"
        exit 1
    fi
}

Uninstall_Redis()
{
    echo "Uninstalling Redis..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/007-redis.ini"
    Restart_PHP
    Remove_StartUp redis
    rm -rf /usr/local/redis
    rm -f /usr/local/bin/redis-cli /usr/local/bin/redis-server
    Echo_Green "Uninstall Redis completed."
}
