#!/usr/bin/env bash
# MySQL 8.4 LTS / 9.7 LTS Upgrade Script (Debian 13+, Native Systemd)

Upgrade_MySQL()
{
    Check_DB
    if [ "${DB_Name}" != "mysql" ]; then
        Echo_Red "Error: MySQL is not installed at /usr/local/mysql."
        exit 1
    fi

    local cur_mysql_ver
    cur_mysql_ver="$(/usr/local/mysql/bin/mysqld --version 2>&1 | awk '{print $3}')"
    echo "Current MySQL version: ${cur_mysql_ver}"
    echo "Supported LTS lines: 8.4.x (e.g. ${Mysql_84_Ver#mysql-}), 9.7.x (e.g. ${Mysql_97_Ver#mysql-})"
    echo "Check official releases at: https://dev.mysql.com/downloads/mysql/"

    read -r -p "Enter target MySQL version (e.g. ${Mysql_84_Ver#mysql-} or ${Mysql_97_Ver#mysql-}): " mysql_version
    if ! [[ "${mysql_version}" =~ ^(8\.4|9\.7)\.[0-9]+(\.[0-9]+)?$ ]]; then
        Echo_Red "Error: Only MySQL 8.4 LTS and 9.7 LTS versions are supported (got '${mysql_version}')."
        exit 1
    fi

    read -r -p "Use official generic binary (linux-glibc2.28-${DB_ARCH}) instead of source compile? (y/n, default n): " Bin
    [ "${Bin}" != "y" ] && Bin="n"

    Verify_DB_Password
    Echo_Yellow "Strongly recommended: backup all databases before upgrading MySQL!"
    echo "Upgrading MySQL: ${cur_mysql_ver} -> ${mysql_version}"
    Press_Start

    local target_ver="mysql-${mysql_version}"
    cd "${cur_dir}/src" || exit 1
    Download_MySQL_Tarball "${target_ver}" "${Bin}" || exit 1

    # Dump safety backup before stopping
    local backup_sql="/root/mysql_all_databases_${Upgrade_Date}.sql.gz"
    Echo_Blue "[+] Dumping logical backup to ${backup_sql}..."
    /usr/local/mysql/bin/mysqldump --defaults-file=~/.my.cnf --all-databases --single-transaction --routines --triggers | gzip > "${backup_sql}" || {
        Echo_Yellow "Warning: Logical dump returned non-zero; continuing only after stopping cleanly."
    }

    Echo_Blue "[+] Stopping MySQL service..."
    systemctl stop mysql.service

    mv /usr/local/mysql "/usr/local/mysql.${Upgrade_Date}"

    if [ "${Bin}" = "y" ]; then
        local bin_dir="${target_ver}-linux-glibc2.28-${DB_ARCH}"
        rm -rf "${cur_dir}/src/${bin_dir}"
        Tar_Cd "${bin_dir}.tar.xz"
        mv "${cur_dir}/src/${bin_dir}" /usr/local/mysql
    else
        Tar_Cd "${target_ver}.tar.gz" "${target_ver}"
        mkdir -p build && cd build || exit 1
        cmake .. \
            -DCMAKE_INSTALL_PREFIX=/usr/local/mysql \
            -DMYSQL_DATADIR="${MySQL_Data_Dir}" \
            -DSYSCONFDIR=/etc \
            -DDEFAULT_CHARSET=utf8mb4 \
            -DDEFAULT_COLLATION=utf8mb4_0900_ai_ci \
            -DWITH_SSL=system \
            -DWITH_ZLIB=system \
            -DENABLED_LOCAL_INFILE=1 \
            -DWITH_UNIT_TESTS=OFF \
            -DCMAKE_BUILD_TYPE=Release || {
            Echo_Red "Error: MySQL cmake failed! Restoring previous /usr/local/mysql..."
            mv "/usr/local/mysql.${Upgrade_Date}" /usr/local/mysql
            systemctl start mysql.service
            TempMycnf_Clean
            exit 1
        }
        Make_Install || {
            Echo_Red "Error: MySQL build failed! Restoring previous /usr/local/mysql..."
            rm -rf /usr/local/mysql
            mv "/usr/local/mysql.${Upgrade_Date}" /usr/local/mysql
            systemctl start mysql.service
            TempMycnf_Clean
            exit 1
        }
    fi

    # Keep existing data dir if it lived inside /usr/local/mysql/var
    if [ "${MySQL_Data_Dir}" = "/usr/local/mysql/var" ] && [ -d "/usr/local/mysql.${Upgrade_Date}/var" ]; then
        rm -rf /usr/local/mysql/var
        mv "/usr/local/mysql.${Upgrade_Date}/var" /usr/local/mysql/var
    fi

    chown -R mysql:mysql /usr/local/mysql "${MySQL_Data_Dir}"
    cp "${cur_dir}/systemd/mysql.service" /etc/systemd/system/mysql.service
    systemctl daemon-reload

    # Strip mysql_native_password=ON if upgrading to MySQL 9.7 LTS
    if [[ "${mysql_version}" == 9.* ]]; then
        sed -i '/^[[:space:]]*mysql_native_password[[:space:]]*=/d' /etc/my.cnf
    fi

    systemctl start mysql.service
    if Wait_For_MySQL; then
        rm -rf "${cur_dir}/src/${target_ver}"
        TempMycnf_Clean
        Echo_Green "MySQL upgraded successfully to $(/usr/local/mysql/bin/mysqld --version 2>&1)"
        Echo_Yellow "Backup files retained: /usr/local/mysql.${Upgrade_Date} and ${backup_sql}"
    else
        Echo_Red "Error: Upgraded MySQL failed to start! Check ${MySQL_Data_Dir}/mysql.err"
        TempMycnf_Clean
        exit 1
    fi
}
