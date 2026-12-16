#!/usr/bin/env bash
# Reset MySQL 8.4 LTS / 9.7 LTS root password (Debian 13+, Native Systemd)
set -euo pipefail

if [ "$(id -u)" != "0" ]; then
    echo "Error: You must be root to run this script!"
    exit 1
fi

if [ ! -x /usr/local/mysql/bin/mysqld ]; then
    echo "Error: MySQL is not installed at /usr/local/mysql."
    exit 1
fi

read -r -s -p "Enter new MySQL root password: " DB_Root_Password
echo ""
if [ -z "${DB_Root_Password}" ]; then
    echo "Error: Password cannot be empty."
    exit 1
fi

escaped_pass="${DB_Root_Password//\\/\\\\}"
escaped_pass="${escaped_pass//\'/\'\'}"

init_sql="$(mktemp /tmp/mysql-reset-XXXXXX.sql)"
trap 'rm -f "${init_sql}"' EXIT
chmod 600 "${init_sql}"
chown mysql:mysql "${init_sql}"
cat >"${init_sql}" <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${escaped_pass}';
FLUSH PRIVILEGES;
EOF

echo "Stopping MySQL service..."
systemctl stop mysql.service

echo "Applying new root password via --init-file..."
su -s /bin/bash mysql -c "/usr/local/mysql/bin/mysqld --defaults-file=/etc/my.cnf --init-file='${init_sql}' --daemonize"

for _ in $(seq 1 20); do
    if [ -S /tmp/mysql.sock ]; then
        break
    fi
    sleep 1
done

MYSQL_PWD="${DB_Root_Password}" /usr/local/mysql/bin/mysqladmin --socket=/tmp/mysql.sock -u root shutdown 2>/dev/null || pkill -TERM mysqld || true
sleep 2
rm -f "${init_sql}"

echo "Starting MySQL service..."
systemctl start mysql.service
echo "MySQL root password reset completed."
