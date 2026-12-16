#!/usr/bin/env bash
# Multiple PHP (8.4 / 8.5 / 8.6) Upgrade Script (Debian 13+, Native Systemd)

Upgrade_Multiplephp()
{
    echo "Select installed Multiple PHP branch to upgrade:"
    local found=0
    for short in 8.4 8.5 8.6; do
        if [ -x "/usr/local/php${short}/bin/php-config" ]; then
            local ver
            ver="$("/usr/local/php${short}/bin/php-config" --version)"
            Echo_Green "  ${short}: /usr/local/php${short} (current: ${ver})"
            found=1
        fi
    done

    if [ "${found}" -eq 0 ]; then
        Echo_Red "No multiple PHP versions (8.4/8.5/8.6) found."
        exit 1
    fi

    read -r -p "Enter branch to upgrade (8.4, 8.5 or 8.6): " mphp_branch
    if ! [[ "${mphp_branch}" =~ ^8\.[456]$ ]] || [ ! -x "/usr/local/php${mphp_branch}/bin/php-config" ]; then
        Echo_Red "Error: PHP ${mphp_branch} is not installed."
        exit 1
    fi

    local cur_ver
    cur_ver="$("/usr/local/php${mphp_branch}/bin/php-config" --version)"
    read -r -p "Enter target PHP ${mphp_branch}.x version (current ${cur_ver}): " php_version
    if ! [[ "${php_version}" =~ ^${mphp_branch}\.[0-9]+$ ]]; then
        Echo_Red "Error: Version must match ${mphp_branch}.x (got '${php_version}')."
        exit 1
    fi

    echo "Upgrading PHP ${mphp_branch}: ${cur_ver} -> ${php_version}"
    Press_Start

    local target_ver="php-${php_version}"
    local target_prefix="/usr/local/php${mphp_branch}"
    local target_sock="/tmp/php-cgi${mphp_branch}.sock"
    local target_service="php-fpm${mphp_branch}"

    cd "${cur_dir}/src" || exit 1
    Download_PHP_Tarball "${target_ver}" || exit 1

    systemctl stop "${target_service}.service" || true
    mv "${target_prefix}" "${target_prefix}.${Upgrade_Date}"

    if ! Compile_And_Install_PHP "${target_ver}" "${target_prefix}" "${target_sock}" "${target_service}" "n"; then
        Echo_Red "Error: PHP ${mphp_branch} build failed! Restoring ${target_prefix}.${Upgrade_Date}..."
        rm -rf "${target_prefix}" "${cur_dir}/src/${target_ver}"
        mv "${target_prefix}.${Upgrade_Date}" "${target_prefix}"
        systemctl start "${target_service}.service" || true
        exit 1
    fi
    LNMP_PHP_Opt "${target_prefix}/etc/php-fpm.conf"

    rm -rf "${cur_dir}/src/${target_ver}"

    StartUp "${target_service}"
    StartOrStop start "${target_service}"

    if [ -x "${target_prefix}/sbin/php-fpm" ] && systemctl is-active --quiet "${target_service}.service"; then
        Echo_Green "PHP ${mphp_branch} upgraded successfully to $("${target_prefix}/bin/php" -v | head -n 1)"
        Echo_Yellow "Backup retained at ${target_prefix}.${Upgrade_Date}"
    else
        Echo_Red "Error: Upgrade failed! Restoring ${target_prefix}.${Upgrade_Date}..."
        rm -rf "${target_prefix}"
        mv "${target_prefix}.${Upgrade_Date}" "${target_prefix}"
        systemctl start "${target_service}.service" || true
        exit 1
    fi
}
