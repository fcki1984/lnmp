#!/usr/bin/env bash
# MySQL 8.4 LTS & 9.7 LTS Installer (Debian 13+, Native Systemd)

MySQL_Opt()
{
    if [[ ${MemTotal} -gt 1024 && ${MemTotal} -lt 2048 ]]; then
        sed -i "s#^table_open_cache.*#table_open_cache = 256#" /etc/my.cnf
        sed -i "s#^sort_buffer_size.*#sort_buffer_size = 1M#" /etc/my.cnf
        sed -i "s#^read_buffer_size.*#read_buffer_size = 1M#" /etc/my.cnf
        sed -i "s#^thread_cache_size.*#thread_cache_size = 16#" /etc/my.cnf
        sed -i "s#^tmp_table_size.*#tmp_table_size = 32M#" /etc/my.cnf
        sed -i "s#^max_heap_table_size.*#max_heap_table_size = 32M#" /etc/my.cnf
        sed -i "s#^innodb_buffer_pool_size.*#innodb_buffer_pool_size = 256M#" /etc/my.cnf
        sed -i "s#^innodb_redo_log_capacity.*#innodb_redo_log_capacity = 128M#" /etc/my.cnf
    elif [[ ${MemTotal} -ge 2048 && ${MemTotal} -lt 4096 ]]; then
        sed -i "s#^table_open_cache.*#table_open_cache = 512#" /etc/my.cnf
        sed -i "s#^sort_buffer_size.*#sort_buffer_size = 2M#" /etc/my.cnf
        sed -i "s#^read_buffer_size.*#read_buffer_size = 2M#" /etc/my.cnf
        sed -i "s#^thread_cache_size.*#thread_cache_size = 32#" /etc/my.cnf
        sed -i "s#^tmp_table_size.*#tmp_table_size = 64M#" /etc/my.cnf
        sed -i "s#^max_heap_table_size.*#max_heap_table_size = 64M#" /etc/my.cnf
        sed -i "s#^innodb_buffer_pool_size.*#innodb_buffer_pool_size = 512M#" /etc/my.cnf
        sed -i "s#^innodb_redo_log_capacity.*#innodb_redo_log_capacity = 256M#" /etc/my.cnf
    elif [[ ${MemTotal} -ge 4096 && ${MemTotal} -lt 8192 ]]; then
        sed -i "s#^table_open_cache.*#table_open_cache = 1024#" /etc/my.cnf
        sed -i "s#^sort_buffer_size.*#sort_buffer_size = 2M#" /etc/my.cnf
        sed -i "s#^read_buffer_size.*#read_buffer_size = 2M#" /etc/my.cnf
        sed -i "s#^thread_cache_size.*#thread_cache_size = 64#" /etc/my.cnf
        sed -i "s#^tmp_table_size.*#tmp_table_size = 64M#" /etc/my.cnf
        sed -i "s#^max_heap_table_size.*#max_heap_table_size = 64M#" /etc/my.cnf
        sed -i "s#^innodb_buffer_pool_size.*#innodb_buffer_pool_size = 1024M#" /etc/my.cnf
        sed -i "s#^innodb_redo_log_capacity.*#innodb_redo_log_capacity = 512M#" /etc/my.cnf
    elif [[ ${MemTotal} -ge 8192 && ${MemTotal} -lt 16384 ]]; then
        sed -i "s#^table_open_cache.*#table_open_cache = 2048#" /etc/my.cnf
        sed -i "s#^sort_buffer_size.*#sort_buffer_size = 4M#" /etc/my.cnf
        sed -i "s#^read_buffer_size.*#read_buffer_size = 4M#" /etc/my.cnf
        sed -i "s#^thread_cache_size.*#thread_cache_size = 128#" /etc/my.cnf
        sed -i "s#^tmp_table_size.*#tmp_table_size = 128M#" /etc/my.cnf
        sed -i "s#^max_heap_table_size.*#max_heap_table_size = 128M#" /etc/my.cnf
        sed -i "s#^innodb_buffer_pool_size.*#innodb_buffer_pool_size = 2048M#" /etc/my.cnf
        sed -i "s#^innodb_redo_log_capacity.*#innodb_redo_log_capacity = 1024M#" /etc/my.cnf
    elif [[ ${MemTotal} -ge 16384 ]]; then
        sed -i "s#^table_open_cache.*#table_open_cache = 4096#" /etc/my.cnf
        sed -i "s#^sort_buffer_size.*#sort_buffer_size = 8M#" /etc/my.cnf
        sed -i "s#^read_buffer_size.*#read_buffer_size = 8M#" /etc/my.cnf
        sed -i "s#^thread_cache_size.*#thread_cache_size = 256#" /etc/my.cnf
        sed -i "s#^tmp_table_size.*#tmp_table_size = 256M#" /etc/my.cnf
        sed -i "s#^max_heap_table_size.*#max_heap_table_size = 256M#" /etc/my.cnf
        sed -i "s#^innodb_buffer_pool_size.*#innodb_buffer_pool_size = 4096M#" /etc/my.cnf
        sed -i "s#^innodb_redo_log_capacity.*#innodb_redo_log_capacity = 2048M#" /etc/my.cnf
    fi
}

Check_MySQL_Data_Dir()
{
    if [ -d "${MySQL_Data_Dir}" ] && [ -n "$(ls -A "${MySQL_Data_Dir}" 2>/dev/null)" ]; then
        local datetime
        datetime="$(date +"%Y%m%d%H%M%S")"
        local backup_dir="/root/mysql-data-dir-backup-${datetime}"
        mkdir -p "${backup_dir}"
        mv "${MySQL_Data_Dir}"/* "${backup_dir}/"
        Echo_Yellow "Existing MySQL data backed up to ${backup_dir}"
    else
        mkdir -p "${MySQL_Data_Dir}"
    fi
    chmod 750 "${MySQL_Data_Dir}"
}

Wait_For_MySQL()
{
    local i
    for i in $(seq 1 30); do
        if [ -S /tmp/mysql.sock ] && /usr/local/mysql/bin/mysqladmin --socket=/tmp/mysql.sock ping >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    return 1
}

Write_MySQL_Conf()
{
    cat >/etc/my.cnf <<EOF
[client]
port = 3306
socket = /tmp/mysql.sock

[mysqld]
user = mysql
port = 3306
bind-address = 127.0.0.1
socket = /tmp/mysql.sock
basedir = /usr/local/mysql
datadir = ${MySQL_Data_Dir}
log_error = ${MySQL_Data_Dir}/mysql.err
pid_file = ${MySQL_Data_Dir}/mysql.pid

character-set-server = utf8mb4
collation-server = utf8mb4_0900_ai_ci
default_storage_engine = InnoDB
transaction_isolation = READ-COMMITTED

skip-external-locking
max_allowed_packet = 64M
table_open_cache = 128
sort_buffer_size = 512K
net_buffer_length = 8K
read_buffer_size = 256K
read_rnd_buffer_size = 512K
thread_cache_size = 8
tmp_table_size = 32M
max_heap_table_size = 32M
max_connections = 500
max_connect_errors = 100
open_files_limit = 65535

log-bin = mysql-bin
server-id = 1
binlog_expire_logs_seconds = 864000

innodb_file_per_table = 1
innodb_buffer_pool_size = 128M
innodb_redo_log_capacity = 128M
innodb_log_buffer_size = 16M
innodb_flush_log_at_trx_commit = 1
innodb_lock_wait_timeout = 50

[mysqldump]
quick
max_allowed_packet = 64M

[mysql]
no-auto-rehash
EOF
}

MySQL_Sec_Setting()
{
    if [ -d "/etc/mysql" ]; then
        mv /etc/mysql "/etc/mysql.backup.$(date +%Y%m%d%H%M%S)"
    fi

    ln -sf /usr/local/mysql/bin/mysql /usr/bin/mysql
    ln -sf /usr/local/mysql/bin/mysqldump /usr/bin/mysqldump
    ln -sf /usr/local/mysql/bin/mysqladmin /usr/bin/mysqladmin
    ln -sf /usr/local/mysql/bin/mysqlcheck /usr/bin/mysqlcheck

    StartUp mysql
    StartOrStop start mysql
    if ! Wait_For_MySQL; then
        Echo_Red "Error: MySQL failed to start after initialization. Check ${MySQL_Data_Dir}/mysql.err"
        return 1
    fi

    local escaped_pass
    escaped_pass="$(SQL_Escape "${DB_Root_Password}")"

    /usr/local/mysql/bin/mysql --socket=/tmp/mysql.sock -u root <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${escaped_pass}';
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');
DROP DATABASE IF EXISTS test;
FLUSH PRIVILEGES;
EOF

    Make_TempMycnf "${DB_Root_Password}"
    if Do_Query "SELECT VERSION();" >/dev/null 2>&1; then
        Echo_Green "MySQL security hardening & root password setup succeeded."
    else
        Echo_Red "Error: Failed to verify MySQL root login after password setup."
        return 1
    fi

    StartOrStop stop mysql
}

Install_MySQL()
{
    local ver="${Mysql_Ver}"
    if [ -z "${ver}" ]; then
        Echo_Red "Error: Mysql_Ver is empty."
        exit 1
    fi

    rm -f /etc/my.cnf

    if [ "${Bin:-n}" = "y" ]; then
        Echo_Blue "[+] Installing ${ver} using official generic binary (linux-glibc2.28-${DB_ARCH})..."
        local bin_dir="${ver}-linux-glibc2.28-${DB_ARCH}"
        rm -rf "${cur_dir}/src/${bin_dir}"
        Tar_Cd "${bin_dir}.tar.xz"
        rm -rf /usr/local/mysql
        mv "${cur_dir}/src/${bin_dir}" /usr/local/mysql
    else
        Echo_Blue "[+] Compiling & installing ${ver} from official source code..."
        Tar_Cd "${ver}.tar.gz" "${ver}"
        mkdir -p build && cd build || exit 1

        local cmake_args=(
            -DCMAKE_INSTALL_PREFIX=/usr/local/mysql
            -DMYSQL_DATADIR="${MySQL_Data_Dir}"
            -DSYSCONFDIR=/etc
            -DDEFAULT_CHARSET=utf8mb4
            -DDEFAULT_COLLATION=utf8mb4_0900_ai_ci
            -DWITH_SSL=system
            -DWITH_ZLIB=system
            -DENABLED_LOCAL_INFILE=1
            -DWITH_UNIT_TESTS=OFF
            -DCMAKE_BUILD_TYPE=Release
        )
        if [ "${SelectMalloc:-1}" = "2" ]; then
            cmake_args+=(-DCMAKE_EXE_LINKER_FLAGS="-ljemalloc")
        fi

        cmake .. "${cmake_args[@]}" || {
            Echo_Red "Error: MySQL cmake configure failed."
            exit 1
        }
        Make_Install || {
            Echo_Red "Error: MySQL compilation failed."
            exit 1
        }
    fi

    getent group mysql >/dev/null || groupadd -r mysql
    id -u mysql >/dev/null 2>&1 || useradd -r -s /usr/sbin/nologin -M -g mysql mysql

    Write_MySQL_Conf
    MySQL_Opt
    Check_MySQL_Data_Dir

    chown -R mysql:mysql /usr/local/mysql "${MySQL_Data_Dir}"
    /usr/local/mysql/bin/mysqld --defaults-file=/etc/my.cnf --initialize-insecure --basedir=/usr/local/mysql --datadir="${MySQL_Data_Dir}" --user=mysql
    chown -R mysql:mysql "${MySQL_Data_Dir}"

    cp "${cur_dir}/systemd/mysql.service" /etc/systemd/system/mysql.service

    cat >/etc/ld.so.conf.d/mysql.conf <<EOF
/usr/local/mysql/lib
EOF
    ldconfig

    MySQL_Sec_Setting || exit 1
}
