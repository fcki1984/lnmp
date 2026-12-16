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

escaped_pass="${DB_Root_Password//\'/\'\'}"
init_sql="$(mktemp /tmp/mysql-reset-XXXXXX.sql)"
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
sleep 3
/usr/local/mysql/bin/mysqladmin --socket=/tmp/mysql.sock -u root -p"${DB_Root_Password}" shutdown 2>/dev/null || pkill -TERM mysqld || true
sleep 2
rm -f "${init_sql}"

echo "Starting MySQL service..."
systemctl start mysql.service
echo "MySQL root password reset completed."
