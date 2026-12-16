#!/usr/bin/env bash
# Core library for LNMP (Debian 13+ Personal Edition)

Color_Text()
{
    echo -e " \e[0;$2m$1\e[0m"
}

Echo_Red()
{
    echo "$(Color_Text "$1" "31")"
}

Echo_Green()
{
    echo "$(Color_Text "$1" "32")"
}

Echo_Yellow()
{
    echo "$(Color_Text "$1" "33")"
}

Echo_Blue()
{
    echo "$(Color_Text "$1" "34")"
}

Check_Root()
{
    if [ "$(id -u)" != "0" ]; then
        Echo_Red "Error: You must be root to run this script."
        exit 1
    fi
}

Get_OS_Bit()
{
    local machine
    machine="$(uname -m)"
    case "${machine}" in
        x86_64|amd64)
            Is_64bit='y'
            Is_ARM='n'
            ARCH='x86_64'
            DB_ARCH='x86_64'
            ;;
        aarch64|arm64)
            Is_64bit='y'
            Is_ARM='y'
            ARCH='aarch64'
            DB_ARCH='aarch64'
            ;;
        *)
            Echo_Red "Error: Unsupported architecture '${machine}'. Only 64-bit x86_64 and aarch64 are supported."
            exit 1
            ;;
    esac
}

Check_Debian_Env()
{
    Check_Root
    Get_OS_Bit

    if [ ! -r /etc/os-release ]; then
        Echo_Red "Error: /etc/os-release not found. This script only supports Debian 13 or newer."
        exit 1
    fi

    # shellcheck source=/dev/null
    . /etc/os-release

    if [ "${ID:-}" != "debian" ]; then
        Echo_Red "Error: Detected OS '${PRETTY_NAME:-${ID:-unknown}}'. This script only supports Debian 13 or newer."
        exit 1
    fi

    local major_ver="${VERSION_ID%%.*}"
    if ! [[ "${major_ver}" =~ ^[0-9]+$ ]] || [ "${major_ver}" -lt 13 ]; then
        Echo_Red "Error: Detected Debian '${VERSION_ID:-unknown}'. Debian 13 (trixie) or newer is required."
        exit 1
    fi

    if ! command -v systemctl >/dev/null 2>&1; then
        Echo_Red "Error: systemd (systemctl) is required."
        exit 1
    fi

    DISTRO="Debian"
    PM="apt"
    Debian_Version="${VERSION_ID:-}"
    Debian_Codename="${VERSION_CODENAME:-trixie}"
    MemTotal="$(awk '/MemTotal/ {printf("%d\n", $2 / 1024)}' /proc/meminfo)"
    CPUCores="$(nproc 2>/dev/null || echo 1)"
}

# Compatibility aliases
Get_Dist_Name() { Check_Debian_Env; }
Get_Dist_Version() { Check_Debian_Env; }

Check_LNMPConf()
{
    MySQL_Data_Dir="${MySQL_Data_Dir:-/usr/local/mysql/var}"
    Default_Website_Dir="${Default_Website_Dir:-/home/wwwroot/default}"
    Enable_Ngx_FancyIndex="${Enable_Ngx_FancyIndex:-n}"
    Enable_Swap="${Enable_Swap:-y}"
    Install_phpMyAdmin="${Install_phpMyAdmin:-y}"
    Install_Composer="${Install_Composer:-y}"
    Enable_PHP_Exif="${Enable_PHP_Exif:-y}"
    Enable_PHP_Fileinfo="${Enable_PHP_Fileinfo:-y}"
    Enable_PHP_Bz2="${Enable_PHP_Bz2:-y}"
    Enable_PHP_Sodium="${Enable_PHP_Sodium:-y}"
    Enable_PHP_Gmp="${Enable_PHP_Gmp:-y}"
    Enable_PHP_Ldap="${Enable_PHP_Ldap:-n}"
    PHP_Timezone="${PHP_Timezone:-Asia/Shanghai}"
    PHP_Memory_Limit="${PHP_Memory_Limit:-512M}"
    PHP_Max_Upload_Size="${PHP_Max_Upload_Size:-512M}"
}

Print_Sys_Info()
{
    Echo_Blue "System: Debian ${Debian_Version} (${Debian_Codename}) | Arch: ${ARCH} | CPU: ${CPUCores} cores | RAM: ${MemTotal} MB"
    uname -a
    df -h /
}

Print_APP_Ver()
{
    echo "You have chosen:"
    echo "  Stack:  LNMP (Debian 13+ Source Build Edition)"
    echo "  Nginx:  ${Nginx_Ver}"
    if [ "${DBSelect}" = "0" ]; then
        echo "  MySQL:  Do not install"
    else
        local mode="Source compile"
        [ "${Bin}" = "y" ] && mode="Official generic binary (glibc2.28)"
        echo "  MySQL:  ${Mysql_Ver} (${mode})"
    fi
    echo "  PHP:    ${Php_Ver}"
    if [ "${SelectMalloc}" = "2" ]; then
        echo "  Malloc: Jemalloc (Debian libjemalloc)"
    else
        echo "  Malloc: System glibc malloc"
    fi
}

Press_Install()
{
    if [ "${LNMP_Auto:-n}" != "y" ]; then
        echo ""
        Echo_Green "Press any key to start installation... or press Ctrl+C to cancel."
        read -r -n 1 -s _
        echo ""
    fi
    start_time="$(date +%s)"
}

Press_Start()
{
    if [ "${LNMP_Auto:-n}" != "y" ]; then
        echo ""
        Echo_Green "Press any key to continue... or press Ctrl+C to cancel."
        read -r -n 1 -s _
        echo ""
    fi
}

# Hardened HTTPS-only downloader (strict TLS verification, atomic write)
Download_Files()
{
    local URL="$1"
    local FileName="$2"

    if [ -z "${URL}" ] || [ -z "${FileName}" ]; then
        Echo_Red "Error: Download_Files requires URL and FileName."
        return 1
    fi

    if [[ "${URL}" != https://* ]]; then
        Echo_Red "Security Error: Refusing non-HTTPS URL: ${URL}"
        return 1
    fi

    if [ -s "${FileName}" ]; then
        echo "${FileName} [found]"
        return 0
    fi

    echo "Downloading ${FileName} from ${URL}..."
    local tmp_file="${FileName}.tmp.$$"
    rm -f "${tmp_file}"

    if command -v curl >/dev/null 2>&1; then
        if curl --proto '=https' --tlsv1.2 -fL --retry 3 --retry-delay 2 --connect-timeout 30 --progress-bar -o "${tmp_file}" "${URL}"; then
            mv -f "${tmp_file}" "${FileName}"
            return 0
        fi
    elif command -v wget >/dev/null 2>&1; then
        if wget --https-only --secure-protocol=TLSv1_2 --tries=3 --timeout=30 --progress=dot:mega -O "${tmp_file}" "${URL}"; then
            mv -f "${tmp_file}" "${FileName}"
            return 0
        fi
    else
        Echo_Red "Error: Neither curl nor wget is available."
        return 1
    fi

    rm -f "${tmp_file}"
    Echo_Yellow "Warning: Failed to download ${URL}"
    return 1
}

Verify_Sha256()
{
    local FileName="$1"
    local ExpectedSha="$2"

    if [ -z "${ExpectedSha}" ]; then
        return 0
    fi

    local ActualSha
    ActualSha="$(sha256sum "${FileName}" | awk '{print $1}')"
    if [ "${ActualSha}" != "${ExpectedSha}" ]; then
        Echo_Red "Security Error: SHA256 mismatch for ${FileName}!"
        Echo_Red "  Expected: ${ExpectedSha}"
        Echo_Red "  Actual:   ${ActualSha}"
        rm -f "${FileName}"
        return 1
    fi
    Echo_Green "SHA256 verified: ${FileName}"
    return 0
}

Test_Tarball()
{
    local FileName="$1"
    case "${FileName}" in
        *.tar.gz|*.tgz)
            tar tzf "${FileName}" >/dev/null 2>&1
            ;;
        *.tar.bz2)
            tar tjf "${FileName}" >/dev/null 2>&1
            ;;
        *.tar.xz)
            tar tJf "${FileName}" >/dev/null 2>&1
            ;;
        *)
            [ -s "${FileName}" ]
            ;;
    esac
}

Verify_Tarball()
{
    local FileName="$1"
    local URL="${2:-}"

    if [ ! -s "${FileName}" ]; then
        Echo_Red "Error: ${FileName} is missing or empty."
        return 1
    fi

    if Test_Tarball "${FileName}"; then
        return 0
    fi

    Echo_Yellow "Warning: ${FileName} failed archive integrity check, re-downloading..."
    rm -f "${FileName}"
    if [ -n "${URL}" ]; then
        Download_Files "${URL}" "${FileName}" || return 1
    fi

    if ! Test_Tarball "${FileName}"; then
        Echo_Red "Error: Integrity verification failed for ${FileName}."
        rm -f "${FileName}"
        return 1
    fi
    return 0
}

Tar_Cd()
{
    local FileName="$1"
    local DirName="${2:-}"

    cd "${cur_dir}/src" || exit 1
    if [ -n "${DirName}" ] && [ -d "${DirName}" ]; then
        rm -rf "${DirName}"
    fi

    echo "Extracting ${FileName}..."
    case "${FileName}" in
        *.tar.gz|*.tgz)
            tar zxf "${FileName}"
            ;;
        *.tar.bz2)
            tar jxf "${FileName}"
            ;;
        *.tar.xz)
            tar Jxf "${FileName}"
            ;;
        *)
            Echo_Red "Error: Unsupported archive format: ${FileName}"
            exit 1
            ;;
    esac

    if [ -n "${DirName}" ]; then
        echo "Entering ${DirName}..."
        cd "${DirName}" || exit 1
    fi
}

Download_MySQL_Tarball()
{
    local ver="$1"
    local use_bin="${2:-n}"
    local ver_short
    ver_short="$(echo "${ver}" | sed 's/^mysql-//' | cut -d. -f1-2)"

    local filename
    if [ "${use_bin}" = "y" ]; then
        filename="${ver}-linux-glibc2.28-${DB_ARCH}.tar.xz"
    else
        filename="${ver}.tar.gz"
    fi

    local primary_url="https://cdn.mysql.com/Downloads/MySQL-${ver_short}/${filename}"
    local archive_url="https://cdn.mysql.com/archives/mysql-${ver_short}/${filename}"

    if ! Download_Files "${primary_url}" "${filename}"; then
        Download_Files "${archive_url}" "${filename}" || {
            Echo_Red "Error: Failed to download ${filename} from official MySQL CDN."
            return 1
        }
    fi
    Verify_Tarball "${filename}" "${primary_url}"
}

Download_PHP_Tarball()
{
    local ver="$1"
    local num_ver="${ver#php-}"
    local filename="${ver}.tar.xz"
    local url="https://www.php.net/distributions/${filename}"

    if ! Download_Files "${url}" "${filename}"; then
        Echo_Red "Error: Failed to download ${filename} from php.net."
        return 1
    fi
    Verify_Tarball "${filename}" "${url}" || return 1

    # Verify SHA256 against official php.net releases API when reachable
    if command -v curl >/dev/null 2>&1; then
        local expected_sha
        expected_sha="$(curl --proto '=https' --tlsv1.2 -fsSL --connect-timeout 15 "https://www.php.net/releases/index.php?json&version=${num_ver}" 2>/dev/null \
            | grep -oE "\"filename\":\"${filename}\"[^}]*\"sha256\":\"[0-9a-f]{64}\"" \
            | grep -oE "[0-9a-f]{64}" | head -n 1 || true)"
        if [ -n "${expected_sha}" ]; then
            Verify_Sha256 "${filename}" "${expected_sha}" || return 1
        fi
    fi
    return 0
}

Make_Install()
{
    local jobs="${CPUCores:-$(nproc 2>/dev/null || echo 1)}"
    if ! make -j "${jobs}"; then
        make || return 1
    fi
    make install
}

PHP_Make_Install()
{
    Make_Install
}

SQL_Escape()
{
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\'/\'\'}"
    printf '%s' "${s}"
}

Prepare_PHP_Ext_Build()
{
    export PKG_CONFIG_PATH="/usr/lib/${ARCH}-linux-gnu/pkgconfig:/usr/local/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
}

# Native systemd helpers
StartUp()
{
    local svc="$1"
    systemctl daemon-reload
    systemctl enable "${svc}.service"
}

Remove_StartUp()
{
    local svc="$1"
    systemctl stop "${svc}.service" 2>/dev/null || true
    systemctl disable "${svc}.service" 2>/dev/null || true
    rm -f "/etc/systemd/system/${svc}.service"
    systemctl daemon-reload
}

StartOrStop()
{
    local action="$1"
    local svc="$2"
    systemctl "${action}" "${svc}.service"
}

Check_DB()
{
    if [ -s /usr/local/mysql/bin/mysql ] && [ -s /usr/local/mysql/bin/mysqld ]; then
        MySQL_Bin="/usr/local/mysql/bin/mysql"
        MySQL_Config="/usr/local/mysql/bin/mysql_config"
        MySQL_Dir="/usr/local/mysql"
        Is_MySQL="y"
        DB_Name="mysql"
    else
        Is_MySQL="n"
        DB_Name="None"
    fi
}

Check_Stack()
{
    if [ -s /usr/local/php/sbin/php-fpm ] && [ -s /usr/local/nginx/sbin/nginx ]; then
        Get_Stack="lnmp"
    else
        Get_Stack="unknow"
    fi
}

Make_TempMycnf()
{
    local esc_pass="$1"
    esc_pass="${esc_pass//\\/\\\\}"
    esc_pass="${esc_pass//\'/\\\'}"
    cat >~/.my.cnf <<EOF
[client]
user=root
password='${esc_pass}'
socket=/tmp/mysql.sock
EOF
    chmod 600 ~/.my.cnf
}

Do_Query()
{
    echo "$1" >/tmp/.mysql.tmp
    chmod 600 /tmp/.mysql.tmp
    Check_DB
    "${MySQL_Bin}" --defaults-file=~/.my.cnf </tmp/.mysql.tmp
    local rc=$?
    rm -f /tmp/.mysql.tmp
    return ${rc}
}

Verify_DB_Password()
{
    Check_DB
    if [ "${DB_Name}" = "None" ]; then
        Echo_Red "Error: MySQL is not installed."
        exit 1
    fi
    local status=1
    while [ ${status} -eq 1 ]; do
        read -r -s -p "Enter current root password of MySQL: " DB_Root_Password
        echo ""
        Make_TempMycnf "${DB_Root_Password}"
        if Do_Query "" >/dev/null 2>&1; then
            Echo_Green "OK, MySQL root password verified."
            status=0
        else
            Echo_Red "Error: Incorrect MySQL root password, please try again."
            status=1
        fi
    done
}

TempMycnf_Clean()
{
    rm -f ~/.my.cnf /tmp/.mysql.tmp
}

DB_Selection()
{
    if [ -z "${DBSelect:-}" ]; then
        echo "========================================================================="
        echo "Select MySQL Version to Install:"
        echo "  0: Do not install MySQL"
        echo "  1: Install MySQL 8.4 LTS (${Mysql_84_Ver}) [Default]"
        echo "  2: Install MySQL 9.7 LTS (${Mysql_97_Ver})"
        read -r -p "Enter your choice (0, 1 or 2, default 1): " DBSelect
    fi

    case "${DBSelect}" in
        0)
            echo "You chose not to install MySQL."
            ;;
        1|"")
            DBSelect="1"
            echo "Selected: MySQL 8.4 LTS (${Mysql_84_Ver})"
            ;;
        2)
            echo "Selected: MySQL 9.7 LTS (${Mysql_97_Ver})"
            ;;
        *)
            Echo_Yellow "Invalid choice '${DBSelect}', defaulting to MySQL 8.4 LTS (${Mysql_84_Ver})."
            DBSelect="1"
            ;;
    esac

    if [ "${DBSelect}" != "0" ]; then
        if [ -z "${Bin:-}" ]; then
            echo ""
            echo "MySQL installation method:"
            echo "  n: Compile from official source code [Default, requires >= 4GB RAM/swap]"
            echo "  y: Install official MySQL generic binary (linux-glibc2.28-${DB_ARCH}, much faster)"
            read -r -p "Use official generic binary instead of compiling from source? (y/n, default n): " Bin
        fi
        if [ "${Bin}" != "y" ]; then
            Bin="n"
        fi

        if [ -z "${DB_Root_Password:-}" ]; then
            local default_pass
            default_pass="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | cut -c1-16)"
            echo ""
            read -r -p "Set MySQL root password (leave empty for random '${default_pass}'): " DB_Root_Password
            if [ -z "${DB_Root_Password}" ]; then
                DB_Root_Password="${default_pass}"
            fi
        fi
    fi
}

PHP_Selection()
{
    if [ -z "${PHPSelect:-}" ]; then
        echo "========================================================================="
        echo "Select PHP Version to Compile & Install:"
        echo "  1: Install PHP 8.4 (${Php_84_Ver}) [Default - recommended for Nextcloud]"
        echo "  2: Install PHP 8.5 (${Php_85_Ver})"
        echo "  3: Install PHP 8.6 (${Php_86_Ver})"
        read -r -p "Enter your choice (1, 2 or 3, default 1): " PHPSelect
    fi

    case "${PHPSelect}" in
        1|"")
            PHPSelect="1"
            echo "Selected: PHP 8.4 (${Php_84_Ver})"
            ;;
        2)
            echo "Selected: PHP 8.5 (${Php_85_Ver})"
            ;;
        3)
            echo "Selected: PHP 8.6 (${Php_86_Ver})"
            ;;
        *)
            Echo_Yellow "Invalid choice '${PHPSelect}', defaulting to PHP 8.4 (${Php_84_Ver})."
            PHPSelect="1"
            ;;
    esac
}

Memory_Allocator_Selection()
{
    if [ -z "${SelectMalloc:-}" ]; then
        echo "========================================================================="
        echo "Select Memory Allocator:"
        echo "  1: System default glibc malloc [Default]"
        echo "  2: Jemalloc (Debian libjemalloc-dev)"
        read -r -p "Enter your choice (1 or 2, default 1): " SelectMalloc
    fi

    case "${SelectMalloc}" in
        2)
            echo "Selected: Jemalloc"
            ;;
        *)
            SelectMalloc="1"
            echo "Selected: System glibc malloc"
            ;;
    esac
}

Display_Selection()
{
    DB_Selection
    PHP_Selection
    Memory_Allocator_Selection
    Resolve_Selected_Versions
}

Dispaly_Selection() { Display_Selection; }
