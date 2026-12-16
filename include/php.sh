#!/usr/bin/env bash
# PHP 8.4 / 8.5 / 8.6 Source Compiler & Configurator (Debian 13+, Native Systemd)

# Returns 0 if PHP version is >= 8.5 (where OPcache is built-in and --enable-opcache is removed)
PHP_Has_Builtin_Opcache()
{
    local ver_num="${1#php-}"
    local major minor
    major="$(echo "${ver_num}" | cut -d. -f1)"
    minor="$(echo "${ver_num}" | cut -d. -f2)"
    if [ "${major}" -gt 8 ] || { [ "${major}" -eq 8 ] && [ "${minor}" -ge 5 ]; }; then
        return 0
    fi
    return 1
}

Write_PHP_Opcache_Ini()
{
    local php_prefix="$1"
    local php_ver="$2"
    local ini_file="${php_prefix}/conf.d/004-opcache.ini"

    mkdir -p "${php_prefix}/conf.d"
    if PHP_Has_Builtin_Opcache "${php_ver}"; then
        # PHP 8.5+: OPcache is compiled into PHP core; loading zend_extension=opcache.so emits a warning
        cat >"${ini_file}" <<EOF
[opcache]
opcache.enable=1
opcache.enable_cli=1
opcache.memory_consumption=256
opcache.interned_strings_buffer=16
opcache.max_accelerated_files=10000
opcache.revalidate_freq=60
opcache.save_comments=1
opcache.jit=tracing
opcache.jit_buffer_size=64M
EOF
    else
        # PHP 8.4: shared zend_extension
        cat >"${ini_file}" <<EOF
[opcache]
zend_extension=opcache.so
opcache.enable=1
opcache.enable_cli=1
opcache.memory_consumption=256
opcache.interned_strings_buffer=16
opcache.max_accelerated_files=10000
opcache.revalidate_freq=60
opcache.save_comments=1
opcache.jit=tracing
opcache.jit_buffer_size=64M
EOF
    fi
}

Install_Composer()
{
    if [ "${Install_Composer:-y}" != "y" ]; then
        return 0
    fi

    Echo_Blue "[+] Installing Composer from official getcomposer.org with SHA-384 verification..."
    local expected_sig actual_sig tmp_setup
    tmp_setup="/tmp/composer-setup.$$.php"

    expected_sig="$(curl --proto '=https' --tlsv1.2 -fsSL --connect-timeout 30 https://composer.github.io/installer.sig || true)"
    if [ -z "${expected_sig}" ]; then
        Echo_Yellow "Warning: Could not fetch Composer signature; skipping Composer installation."
        return 0
    fi

    if ! Download_Files "https://getcomposer.org/installer" "${tmp_setup}"; then
        rm -f "${tmp_setup}"
        Echo_Yellow "Warning: Failed to download Composer installer."
        return 0
    fi

    actual_sig="$(/usr/local/php/bin/php -r "echo hash_file('sha384', '${tmp_setup}');")"
    if [ "${expected_sig}" != "${actual_sig}" ]; then
        rm -f "${tmp_setup}"
        Echo_Red "Security Error: Composer installer SHA-384 mismatch! Aborting Composer install."
        return 1
    fi

    /usr/local/php/bin/php "${tmp_setup}" --quiet --install-dir=/usr/local/bin --filename=composer
    local rc=$?
    rm -f "${tmp_setup}"
    if [ ${rc} -eq 0 ]; then
        Echo_Green "Composer installed successfully."
    else
        Echo_Yellow "Warning: Composer installation returned exit code ${rc}."
    fi
}

# Unified source build for main PHP (/usr/local/php) and multi-PHP (/usr/local/php8.X)
Compile_And_Install_PHP()
{
    local php_ver="$1"
    local php_prefix="$2"
    local fpm_sock="$3"
    local service_name="$4"
    local is_main="${5:-y}"

    Echo_Blue "[+] Compiling & installing ${php_ver} into ${php_prefix}..."
    Tar_Cd "${php_ver}.tar.xz" "${php_ver}"

    local configure_args=(
        --prefix="${php_prefix}"
        --with-config-file-path="${php_prefix}/etc"
        --with-config-file-scan-dir="${php_prefix}/conf.d"
        --enable-fpm
        --with-fpm-user=www
        --with-fpm-group=www
        --enable-mysqlnd
        --with-mysqli=mysqlnd
        --with-pdo-mysql=mysqlnd
        --with-mysql-sock=/tmp/mysql.sock
        --with-openssl
        --with-zlib
        --with-curl
        --enable-gd
        --with-freetype
        --with-jpeg
        --with-webp
        --with-avif
        --with-zip
        --enable-xml
        --disable-rpath
        --enable-bcmath
        --enable-shmop
        --enable-sysvsem
        --enable-mbstring
        --enable-intl
        --enable-pcntl
        --enable-ftp
        --enable-sockets
        --enable-soap
        --with-gettext
        --with-xsl
        --with-password-argon2
    )

    # Guard optional/deprecated flags across PHP 8.4 / 8.5 / 8.6+
    if grep -q -- '--enable-mbregex' ./configure; then
        configure_args+=(--enable-mbregex)
    fi
    if grep -q -- '--with-pear' ./configure; then
        configure_args+=(--with-pear)
    fi

    # PHP 8.4 uses --enable-opcache; PHP 8.5+ makes OPcache mandatory/built-in and removed the flag
    if ! PHP_Has_Builtin_Opcache "${php_ver}"; then
        configure_args+=(--enable-opcache)
    fi

    if [ "${Enable_PHP_Fileinfo:-y}" = "n" ]; then
        configure_args+=(--disable-fileinfo)
    fi
    if [ "${Enable_PHP_Exif:-y}" = "y" ]; then
        configure_args+=(--enable-exif)
    fi
    if [ "${Enable_PHP_Bz2:-y}" = "y" ]; then
        configure_args+=(--with-bz2)
    fi
    if [ "${Enable_PHP_Sodium:-y}" = "y" ]; then
        configure_args+=(--with-sodium)
    fi
    if [ "${Enable_PHP_Gmp:-y}" = "y" ]; then
        configure_args+=(--with-gmp)
    fi
    if [ "${Enable_PHP_Ldap:-n}" = "y" ]; then
        configure_args+=(--with-ldap --with-ldap-sasl)
    fi

    # Optional user-provided extra options
    if [ -n "${PHP_Modules_Options:-}" ]; then
        # shellcheck disable=SC2206
        local extra_opts=(${PHP_Modules_Options})
        configure_args+=("${extra_opts[@]}")
    fi

    ./configure "${configure_args[@]}" || {
        Echo_Red "Error: ${php_ver} configure failed."
        return 1
    }
    PHP_Make_Install || {
        Echo_Red "Error: ${php_ver} make/install failed."
        return 1
    }

    mkdir -p "${php_prefix}/etc" "${php_prefix}/conf.d" "${php_prefix}/var/run" "${php_prefix}/var/log"
    cp php.ini-production "${php_prefix}/etc/php.ini"

    if [ "${is_main}" = "y" ]; then
        ln -sf "${php_prefix}/bin/php" /usr/bin/php
        ln -sf "${php_prefix}/bin/phpize" /usr/bin/phpize
        [ -x "${php_prefix}/bin/pear" ] && ln -sf "${php_prefix}/bin/pear" /usr/bin/pear
        [ -x "${php_prefix}/bin/pecl" ] && ln -sf "${php_prefix}/bin/pecl" /usr/bin/pecl
        ln -sf "${php_prefix}/sbin/php-fpm" /usr/bin/php-fpm
    fi

    # Tune php.ini for Nextcloud / photo gallery & hardened defaults
    # Note: disable_functions is applied in php-fpm.conf (web only) so CLI tools (composer, Nextcloud occ) work cleanly.
    local ini="${php_prefix}/etc/php.ini"
    sed -i "s#^memory_limit =.*#memory_limit = ${PHP_Memory_Limit:-512M}#" "${ini}"
    sed -i "s#^post_max_size =.*#post_max_size = ${PHP_Max_Upload_Size:-512M}#" "${ini}"
    sed -i "s#^upload_max_filesize =.*#upload_max_filesize = ${PHP_Max_Upload_Size:-512M}#" "${ini}"
    sed -i "s#^;date.timezone =.*#date.timezone = ${PHP_Timezone:-Asia/Shanghai}#" "${ini}"
    sed -i "s#^;cgi.fix_pathinfo=.*#cgi.fix_pathinfo=0#" "${ini}"
    sed -i "s#^expose_php =.*#expose_php = Off#" "${ini}"
    sed -i "s#^max_execution_time =.*#max_execution_time = 300#" "${ini}"
    sed -i "s#^max_input_time =.*#max_input_time = 300#" "${ini}"
    sed -i "s#^pdo_mysql.default_socket=.*#pdo_mysql.default_socket = /tmp/mysql.sock#" "${ini}"
    sed -i "s#^mysqli.default_socket =.*#mysqli.default_socket = /tmp/mysql.sock#" "${ini}"

    Write_PHP_Opcache_Ini "${php_prefix}" "${php_ver}"

    [ -x "${php_prefix}/bin/pear" ] && "${php_prefix}/bin/pear" config-set php_ini "${ini}" >/dev/null 2>&1 || true
    [ -x "${php_prefix}/bin/pecl" ] && "${php_prefix}/bin/pecl" config-set php_ini "${ini}" >/dev/null 2>&1 || true

    # Write php-fpm.conf
    cat >"${php_prefix}/etc/php-fpm.conf" <<EOF
[global]
pid = ${php_prefix}/var/run/php-fpm.pid
error_log = ${php_prefix}/var/log/php-fpm.log
log_level = notice

[www]
listen = ${fpm_sock}
listen.backlog = -1
listen.owner = www
listen.group = www
listen.mode = 0660
user = www
group = www
clear_env = no
pm = dynamic
pm.max_children = 20
pm.start_servers = 4
pm.min_spare_servers = 2
pm.max_spare_servers = 10
pm.max_requests = 1024
pm.process_idle_timeout = 10s
request_terminate_timeout = 300
request_slowlog_timeout = 0
slowlog = var/log/slow.log
php_admin_value[disable_functions] = passthru,exec,system,chroot,chgrp,chown,shell_exec,proc_open,proc_get_status,popen,ini_alter,ini_restore,dl,openlog,syslog,popepassthru,stream_socket_server
EOF

    # Write native systemd unit
    cat >"/etc/systemd/system/${service_name}.service" <<EOF
[Unit]
Description=The PHP FastCGI Process Manager (${php_ver})
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
PIDFile=${php_prefix}/var/run/php-fpm.pid
ExecStart=${php_prefix}/sbin/php-fpm --nodaemonize --fpm-config ${php_prefix}/etc/php-fpm.conf
ExecReload=/bin/kill -USR2 \$MAINPID
ExecStop=/bin/kill -s QUIT \$MAINPID
Restart=on-failure
RestartSec=3
LimitNOFILE=65535
PrivateTmp=false

[Install]
WantedBy=multi-user.target
EOF

    cd "${cur_dir}" || exit 1
}

Install_PHP()
{
    getent group www >/dev/null || groupadd -r www
    id -u www >/dev/null 2>&1 || useradd -r -s /usr/sbin/nologin -M -g www www

    Compile_And_Install_PHP "${Php_Ver}" "/usr/local/php" "/tmp/php-cgi.sock" "php-fpm" "y" || exit 1
    Install_Composer
}

LNMP_PHP_Opt()
{
    local fpm_conf="${1:-/usr/local/php/etc/php-fpm.conf}"
    if [ ! -f "${fpm_conf}" ]; then
        return 0
    fi

    if [[ ${MemTotal} -gt 1024 && ${MemTotal} -le 2048 ]]; then
        sed -i "s#^pm.max_children.*#pm.max_children = 20#" "${fpm_conf}"
        sed -i "s#^pm.start_servers.*#pm.start_servers = 6#" "${fpm_conf}"
        sed -i "s#^pm.min_spare_servers.*#pm.min_spare_servers = 4#" "${fpm_conf}"
        sed -i "s#^pm.max_spare_servers.*#pm.max_spare_servers = 12#" "${fpm_conf}"
    elif [[ ${MemTotal} -gt 2048 && ${MemTotal} -le 4096 ]]; then
        sed -i "s#^pm.max_children.*#pm.max_children = 40#" "${fpm_conf}"
        sed -i "s#^pm.start_servers.*#pm.start_servers = 10#" "${fpm_conf}"
        sed -i "s#^pm.min_spare_servers.*#pm.min_spare_servers = 6#" "${fpm_conf}"
        sed -i "s#^pm.max_spare_servers.*#pm.max_spare_servers = 20#" "${fpm_conf}"
    elif [[ ${MemTotal} -gt 4096 && ${MemTotal} -le 8192 ]]; then
        sed -i "s#^pm.max_children.*#pm.max_children = 60#" "${fpm_conf}"
        sed -i "s#^pm.start_servers.*#pm.start_servers = 16#" "${fpm_conf}"
        sed -i "s#^pm.min_spare_servers.*#pm.min_spare_servers = 8#" "${fpm_conf}"
        sed -i "s#^pm.max_spare_servers.*#pm.max_spare_servers = 30#" "${fpm_conf}"
    elif [[ ${MemTotal} -gt 8192 ]]; then
        sed -i "s#^pm.max_children.*#pm.max_children = 80#" "${fpm_conf}"
        sed -i "s#^pm.start_servers.*#pm.start_servers = 20#" "${fpm_conf}"
        sed -i "s#^pm.min_spare_servers.*#pm.min_spare_servers = 10#" "${fpm_conf}"
        sed -i "s#^pm.max_spare_servers.*#pm.max_spare_servers = 40#" "${fpm_conf}"
    fi
}

Creat_PHP_Tools()
{
    mkdir -p "${Default_Website_Dir}"
    cp "${cur_dir}/conf/index.html" "${Default_Website_Dir}/index.html"
    chown -R www:www "${Default_Website_Dir}"

    if [ "${Install_phpMyAdmin:-y}" = "y" ]; then
        Echo_Blue "[+] Installing ${PhpMyAdmin_Ver}..."
        cd "${cur_dir}/src" || exit 1
        rm -rf "${Default_Website_Dir}/phpmyadmin" "${PhpMyAdmin_Ver}"
        tar Jxf "${PhpMyAdmin_Ver}.tar.xz"
        mv "${PhpMyAdmin_Ver}" "${Default_Website_Dir}/phpmyadmin"
        cp "${cur_dir}/conf/config.inc.php" "${Default_Website_Dir}/phpmyadmin/config.inc.php"

        local secret
        secret="$(openssl rand -hex 16)"
        sed -i "s/LNMPORG/${secret}/g" "${Default_Website_Dir}/phpmyadmin/config.inc.php"
        mkdir -p "${Default_Website_Dir}/phpmyadmin/upload" "${Default_Website_Dir}/phpmyadmin/save"
        chmod -R 755 "${Default_Website_Dir}/phpmyadmin"
        chown -R www:www "${Default_Website_Dir}/phpmyadmin"
        Echo_Green "phpMyAdmin installed to ${Default_Website_Dir}/phpmyadmin (recommend renaming or restricting access)."
    fi
}
