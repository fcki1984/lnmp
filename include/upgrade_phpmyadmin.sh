#!/usr/bin/env bash
# phpMyAdmin Upgrade Script (Debian 13+)

Upgrade_phpMyAdmin()
{
    local default_ver
    default_ver="$(echo "${PhpMyAdmin_Ver}" | cut -d- -f2)"
    echo "Check latest version at: https://www.phpmyadmin.net/downloads/"
    read -r -p "Enter target phpMyAdmin version (default ${default_ver}): " pma_ver
    pma_ver="${pma_ver:-${default_ver}}"
    if ! [[ "${pma_ver}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        Echo_Red "Error: Invalid phpMyAdmin version '${pma_ver}'."
        exit 1
    fi

    read -r -p "Enter phpMyAdmin directory path (default ${Default_Website_Dir}/phpmyadmin): " pma_dir
    pma_dir="${pma_dir:-${Default_Website_Dir}/phpmyadmin}"

    Press_Start

    cd "${cur_dir}/src" || exit 1
    local pkg="phpMyAdmin-${pma_ver}-all-languages"
    local url="https://files.phpmyadmin.net/phpMyAdmin/${pma_ver}/${pkg}.tar.xz"
    Download_Files "${url}" "${pkg}.tar.xz" || exit 1
    Verify_Tarball "${pkg}.tar.xz" "${url}" || exit 1

    if [ -d "${pma_dir}" ]; then
        mv "${pma_dir}" "${pma_dir}.bak.${Upgrade_Date}"
    fi

    tar Jxf "${pkg}.tar.xz"
    mv "${pkg}" "${pma_dir}"
    cp "${cur_dir}/conf/config.inc.php" "${pma_dir}/config.inc.php"

    local secret
    secret="$(openssl rand -hex 16)"
    sed -i "s/LNMPORG/${secret}/g" "${pma_dir}/config.inc.php"
    mkdir -p "${pma_dir}/upload" "${pma_dir}/save"
    chmod -R 755 "${pma_dir}"
    chown -R www:www "${pma_dir}"

    Echo_Green "phpMyAdmin upgraded to ${pma_ver} at ${pma_dir}."
}
