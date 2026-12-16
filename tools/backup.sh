#!/usr/bin/env bash
# Website & MySQL Backup Script (Debian 13+ LNMP Edition)
set -euo pipefail

# ====== Configure These Values Before Running ======
Backup_Home="/home/backup"
MySQL_Dump="/usr/local/mysql/bin/mysqldump"

# Directories to back up (e.g. Nextcloud, photo gallery)
Backup_Dir=("/home/wwwroot/nextcloud")

# MySQL databases to back up
Backup_Database=("nextcloud")

# MySQL credentials (recommended: use a chmod 600 ~/.my.cnf instead of hardcoding password)
MYSQL_UserName="root"
MYSQL_PassWord=""
MYSQL_DefaultsFile="/root/.my.cnf"

# Retention in days
Keep_Days=7
# ===================================================

Today="$(date +"%Y%m%d")"
mkdir -p "${Backup_Home}"

if [ ! -x "${MySQL_Dump}" ]; then
    echo "Error: mysqldump not found at ${MySQL_Dump}."
    exit 1
fi

echo "[+] Backing up website directories..."
for dir in "${Backup_Dir[@]}"; do
    if [ -d "${dir}" ]; then
        parent_dir="$(dirname "${dir}")"
        base_name="$(basename "${dir}")"
        tar -czf "${Backup_Home}/www-${base_name}-${Today}.tar.gz" -C "${parent_dir}" "${base_name}"
    else
        echo "Warning: directory '${dir}' does not exist, skipping."
    fi
done

echo "[+] Backing up MySQL databases..."
for db in "${Backup_Database[@]}"; do
    if [ -r "${MYSQL_DefaultsFile}" ] && [ -z "${MYSQL_PassWord}" ]; then
        "${MySQL_Dump}" --defaults-extra-file="${MYSQL_DefaultsFile}" --single-transaction --routines --triggers "${db}" \
            | gzip > "${Backup_Home}/db-${db}-${Today}.sql.gz"
    else
        MYSQL_PWD="${MYSQL_PassWord}" "${MySQL_Dump}" -u"${MYSQL_UserName}" --single-transaction --routines --triggers "${db}" \
            | gzip > "${Backup_Home}/db-${db}-${Today}.sql.gz"
    fi
done

echo "[+] Pruning backups older than ${Keep_Days} days..."
find "${Backup_Home}" -maxdepth 1 -type f \( -name 'www-*.tar.gz' -o -name 'db-*.sql.gz' \) -mtime +"${Keep_Days}" -delete

echo "[+] Backup completed: ${Backup_Home}"
