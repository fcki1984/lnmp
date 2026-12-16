#!/usr/bin/env bash
# Nginx Source Compiler & Configurator (Debian 13+, System OpenSSL 3.5 + PCRE2 + HTTP/2 + HTTP/3)

Install_Ngx_FancyIndex()
{
    Ngx_FancyIndex_Args=()
    if [ "${Enable_Ngx_FancyIndex:-n}" = "y" ]; then
        Echo_Blue "[+] Downloading official ngx-fancyindex ${NgxFancyIndex_Tag}..."
        cd "${cur_dir}/src" || exit 1
        local url="https://github.com/aperezdc/ngx-fancyindex/archive/refs/tags/${NgxFancyIndex_Tag}.tar.gz"
        local tarball="${NgxFancyIndex_Ver}.tar.gz"
        Download_Files "${url}" "${tarball}" || exit 1
        Verify_Tarball "${tarball}" "${url}" || exit 1
        Tar_Cd "${tarball}"
        Ngx_FancyIndex_Args=(--add-module="${cur_dir}/src/${NgxFancyIndex_Ver}")
    fi
}

Install_Nginx()
{
    Echo_Blue "[+] Compiling & installing ${Nginx_Ver} (using Debian system OpenSSL 3 & PCRE2)..."
    getent group www >/dev/null || groupadd -r www
    id -u www >/dev/null 2>&1 || useradd -r -s /usr/sbin/nologin -M -g www www

    cd "${cur_dir}/src" || exit 1
    Install_Ngx_FancyIndex
    Tar_Cd "${Nginx_Ver}.tar.gz" "${Nginx_Ver}"

    local configure_args=(
        --user=www
        --group=www
        --prefix=/usr/local/nginx
        --with-http_stub_status_module
        --with-http_ssl_module
        --with-http_v2_module
        --with-http_v3_module
        --with-http_gzip_static_module
        --with-http_sub_module
        --with-http_realip_module
        --with-stream
        --with-stream_ssl_module
        --with-stream_ssl_preread_module
        --with-pcre-jit
        --with-threads
        --with-file-aio
    )

    if [ "${SelectMalloc:-1}" = "2" ]; then
        configure_args+=(--with-ld-opt="-ljemalloc")
    fi
    if [ "${#Ngx_FancyIndex_Args[@]}" -gt 0 ]; then
        configure_args+=("${Ngx_FancyIndex_Args[@]}")
    fi
    if [ -n "${Nginx_Modules_Options:-}" ]; then
        # shellcheck disable=SC2206
        local extra_opts=(${Nginx_Modules_Options})
        configure_args+=("${extra_opts[@]}")
    fi

    ./configure "${configure_args[@]}" || {
        Echo_Red "Error: Nginx configure failed."
        exit 1
    }
    Make_Install || {
        Echo_Red "Error: Nginx compilation failed."
        exit 1
    }

    ln -sf /usr/local/nginx/sbin/nginx /usr/bin/nginx

    cd "${cur_dir}" || exit 1
    rm -f /usr/local/nginx/conf/nginx.conf
    cp conf/nginx.conf /usr/local/nginx/conf/nginx.conf
    cp -ra conf/rewrite /usr/local/nginx/conf/
    cp conf/pathinfo.conf /usr/local/nginx/conf/pathinfo.conf
    cp conf/enable-php.conf /usr/local/nginx/conf/enable-php.conf
    cp conf/enable-php-pathinfo.conf /usr/local/nginx/conf/enable-php-pathinfo.conf
    cp conf/enable-php8.4.conf /usr/local/nginx/conf/enable-php8.4.conf
    cp conf/enable-php8.5.conf /usr/local/nginx/conf/enable-php8.5.conf
    cp conf/enable-php8.6.conf /usr/local/nginx/conf/enable-php8.6.conf
    cp -ra conf/example /usr/local/nginx/conf/example

    mkdir -p "${Default_Website_Dir}" /home/wwwlogs /usr/local/nginx/conf/vhost
    chmod 755 /home/wwwlogs
    chown -R www:www "${Default_Website_Dir}"

    if [ "${Default_Website_Dir}" != "/home/wwwroot/default" ]; then
        sed -i "s#/home/wwwroot/default#${Default_Website_Dir}#g" /usr/local/nginx/conf/nginx.conf
    fi

    if [ "${Stack:-lnmp}" = "lnmp" ]; then
        if ! grep -q 'open_basedir=' /usr/local/nginx/conf/fastcgi.conf; then
            echo 'fastcgi_param PHP_ADMIN_VALUE "open_basedir=$document_root/:/tmp/:/proc/";' >> /usr/local/nginx/conf/fastcgi.conf
        fi
    fi

    cp systemd/nginx.service /etc/systemd/system/nginx.service
}
