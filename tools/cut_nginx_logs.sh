#!/usr/bin/env bash
# Daily Nginx log rotation script (Debian 13+ LNMP Edition)
set -euo pipefail

log_files_path="/home/wwwlogs"
log_files_dir="${log_files_path}/$(date -d "yesterday" +"%Y")/$(date -d "yesterday" +"%m")"
log_files_name=(access)
nginx_sbin="/usr/local/nginx/sbin/nginx"
save_days=30

mkdir -p "${log_files_dir}"
yesterday="$(date -d "yesterday" +"%Y%m%d")"

for name in "${log_files_name[@]}"; do
    if [ -f "${log_files_path}/${name}.log" ]; then
        mv "${log_files_path}/${name}.log" "${log_files_dir}/${name}_${yesterday}.log"
    fi
done

find "${log_files_path}" -type f -name '*.log' -mtime +"${save_days}" -delete
"${nginx_sbin}" -s reload
