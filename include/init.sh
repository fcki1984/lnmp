#!/usr/bin/env bash
# Debian 13+ System Initialization, Dependencies & Official Source Downloads

Check_Hosts()
{
    if ! grep -Eq "127\.0\.0\.1[[:space:]]+localhost" /etc/hosts; then
        echo "127.0.0.1 localhost" >> /etc/hosts
    fi
}

Set_Timezone()
{
    local tz="${PHP_Timezone:-Asia/Shanghai}"
    Echo_Blue "[+] Setting timezone to ${tz}..."
    if command -v timedatectl >/dev/null 2>&1; then
        timedatectl set-timezone "${tz}" 2>/dev/null || ln -sf "/usr/share/zoneinfo/${tz}" /etc/localtime
    elif [ -f "/usr/share/zoneinfo/${tz}" ]; then
        ln -sf "/usr/share/zoneinfo/${tz}" /etc/localtime
    fi
}

Deb_InstallNTP()
{
    Echo_Blue "[+] Checking time synchronization..."
    if systemctl list-unit-files chrony.service >/dev/null 2>&1; then
        systemctl enable --now chrony.service 2>/dev/null || true
    elif systemctl list-unit-files systemd-timesyncd.service >/dev/null 2>&1; then
        systemctl enable --now systemd-timesyncd.service 2>/dev/null || true
    else
        apt-get --no-install-recommends install -y systemd-timesyncd >/dev/null 2>&1 || true
        systemctl enable --now systemd-timesyncd.service 2>/dev/null || true
    fi
}

Add_Swap()
{
    local swap_total
    swap_total="$(awk '/SwapTotal/ {printf("%d\n", $2 / 1024)}' /proc/meminfo)"
    if [ "${Enable_Swap}" = "y" ] && [ "${MemTotal}" -lt 4096 ] && [ "${swap_total}" -lt 1024 ]; then
        if [ ! -f /swapfile ]; then
            local swap_mb=2048
            if [ "${DBSelect:-0}" != "0" ] && [ "${Bin:-n}" = "n" ] && [ "${MemTotal}" -lt 4096 ]; then
                swap_mb=4096
            fi
            Echo_Blue "[+] Creating ${swap_mb}MB swapfile for source compilation..."
            fallocate -l "${swap_mb}M" /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count="${swap_mb}" status=none
            chmod 600 /swapfile
            mkswap /swapfile
            swapon /swapfile
            if ! grep -q '^/swapfile ' /etc/fstab; then
                echo '/swapfile none swap sw 0 0' >> /etc/fstab
            fi
        fi
    fi
}

Deb_RemoveAMP()
{
    Echo_Blue "[+] Checking for conflicting Debian web/PHP packages..."
    export DEBIAN_FRONTEND=noninteractive
    for pkg in apache2 apache2-bin nginx nginx-common; do
        if dpkg -s "${pkg}" >/dev/null 2>&1; then
            systemctl stop "${pkg}" 2>/dev/null || true
            apt-get purge -y "${pkg}" || true
        fi
    done
    apt-get autoremove -y >/dev/null 2>&1 || true
}

Deb_Dependent()
{
    Echo_Blue "[+] Installing Debian 13+ build dependencies via official APT..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y

    local packages=(
        build-essential gcc g++ make cmake ninja-build autoconf automake re2c pkg-config
        wget curl git patch unzip xz-utils bzip2 tar cron ca-certificates
        iproute2 psmisc lsof file bison flex m4 gawk libtool-bin
        libssl-dev libpcre2-dev zlib1g-dev libbz2-dev libcurl4-openssl-dev
        libjpeg-dev libpng-dev libwebp-dev libavif-dev libfreetype-dev
        libicu-dev libxml2-dev libxslt1-dev libzip-dev libonig-dev
        libsodium-dev libsqlite3-dev libgmp-dev libldap-dev libsasl2-dev
        libkrb5-dev libpq-dev libreadline-dev libedit-dev libncurses-dev
        libtirpc-dev libaio-dev libnuma-dev libevent-dev libargon2-dev libffi-dev
    )

    apt-get --no-install-recommends install -y "${packages[@]}"

    if [ "${SelectMalloc:-1}" = "2" ]; then
        apt-get --no-install-recommends install -y libjemalloc-dev
    fi
}

Deb_Lib_Opt()
{
    if [ "${SelectMalloc:-1}" = "2" ]; then
        NginxMAOpt="--with-ld-opt='-ljemalloc'"
        MySQL_Malloc_Opt="-DCMAKE_EXE_LINKER_FLAGS=-ljemalloc"
    else
        NginxMAOpt=""
        MySQL_Malloc_Opt=""
    fi

    if ! grep -q '^/usr/local/lib$' /etc/ld.so.conf.d/local.conf 2>/dev/null; then
        echo '/usr/local/lib' > /etc/ld.so.conf.d/local.conf
    fi
    ldconfig
}

Check_Download()
{
    Echo_Blue "[+] Downloading official source archives..."
    mkdir -p "${cur_dir}/src"
    cd "${cur_dir}/src" || exit 1

    # Nginx
    if [ "${Stack:-lnmp}" = "lnmp" ] || [ "${Stack:-lnmp}" = "nginx" ]; then
        Download_Files "https://nginx.org/download/${Nginx_Ver}.tar.gz" "${Nginx_Ver}.tar.gz" || exit 1
        Verify_Tarball "${Nginx_Ver}.tar.gz" "https://nginx.org/download/${Nginx_Ver}.tar.gz" || exit 1
    fi

    # MySQL
    if [ "${Stack:-lnmp}" = "lnmp" ] || [ "${Stack:-lnmp}" = "db" ]; then
        if [ "${DBSelect:-0}" != "0" ] && [ -n "${Mysql_Ver:-}" ]; then
            Download_MySQL_Tarball "${Mysql_Ver}" "${Bin:-n}" || exit 1
        fi
    fi

    # PHP
    if [ "${Stack:-lnmp}" = "lnmp" ] || [ "${Stack:-lnmp}" = "mphp" ]; then
        Download_PHP_Tarball "${Php_Ver}" || exit 1
    fi

    # phpMyAdmin (optional)
    if [ "${Stack:-lnmp}" = "lnmp" ] && [ "${Install_phpMyAdmin:-n}" = "y" ]; then
        local pma_ver_short
        pma_ver_short="$(echo "${PhpMyAdmin_Ver}" | cut -d- -f2)"
        local pma_url="https://files.phpmyadmin.net/phpMyAdmin/${pma_ver_short}/${PhpMyAdmin_Ver}.tar.xz"
        Download_Files "${pma_url}" "${PhpMyAdmin_Ver}.tar.xz" || exit 1
        Verify_Tarball "${PhpMyAdmin_Ver}.tar.xz" "${pma_url}" || exit 1
    fi
}
