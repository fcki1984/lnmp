#!/usr/bin/env bash
# Nginx Upgrade Script (Debian 13+, System OpenSSL 3 + PCRE2 + Systemd)

Upgrade_Nginx()
{
    if [ ! -x /usr/local/nginx/sbin/nginx ]; then
        Echo_Red "Error: Nginx is not installed at /usr/local/nginx."
        exit 1
    fi

    local cur_nginx_ver
    cur_nginx_ver="$(/usr/local/nginx/sbin/nginx -v 2>&1 | awk -F/ '{print $2}')"
    echo "Current Nginx version: ${cur_nginx_ver}"
    echo "Check latest versions at: https://nginx.org/en/download.html"

    local default_ver="${Nginx_Ver#nginx-}"
    read -r -p "Enter target Nginx version (e.g. ${default_ver}): " Nginx_Version
    Nginx_Version="${Nginx_Version:-${default_ver}}"
    if ! [[ "${Nginx_Version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        Echo_Red "Error: Invalid Nginx version format '${Nginx_Version}'."
        exit 1
    fi

    echo "Upgrading Nginx: ${cur_nginx_ver} -> ${Nginx_Version}"
    Press_Start

    cd "${cur_dir}/src" || exit 1
    local tarball="nginx-${Nginx_Version}.tar.gz"
    local url="https://nginx.org/download/${tarball}"
    Download_Files "${url}" "${tarball}" || exit 1
    Verify_Tarball "${tarball}" "${url}" || exit 1

    Install_Ngx_FancyIndex
    Tar_Cd "${tarball}" "nginx-${Nginx_Version}"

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

    if /usr/local/nginx/sbin/nginx -V 2>&1 | grep -q 'ljemalloc'; then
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
    make -j "${CPUCores}" || make || {
        Echo_Red "Error: Nginx build failed."
        exit 1
    }

    mv /usr/local/nginx/sbin/nginx "/usr/local/nginx/sbin/nginx.${Upgrade_Date}"
    cp objs/nginx /usr/local/nginx/sbin/nginx

    if /usr/local/nginx/sbin/nginx -t; then
        echo "Reloading Nginx with new binary..."
        make upgrade || systemctl restart nginx.service
        rm -rf "${cur_dir}/src/nginx-${Nginx_Version}"
        Echo_Green "Nginx upgraded successfully to $(/usr/local/nginx/sbin/nginx -v 2>&1)"
    else
        Echo_Red "Error: nginx -t failed! Rolling back to previous binary..."
        mv "/usr/local/nginx/sbin/nginx.${Upgrade_Date}" /usr/local/nginx/sbin/nginx
        exit 1
    fi
}
