#!/usr/bin/env bash
# Restart php-fpm automatically if target URL returns HTTP 502
set -euo pipefail

CheckURL="${1:-https://localhost}"

STATUS_CODE="$(curl -k -o /dev/null -m 10 --connect-timeout 10 -s -w '%{http_code}' "${CheckURL}")" || STATUS_CODE="000"
if [ "${STATUS_CODE}" = "502" ]; then
    systemctl restart php-fpm.service
fi
