#!/usr/bin/env bash
# Checks disk, memory, CPU and the app's /health endpoint.
set -uo pipefail

DISK_LIMIT=${DISK_LIMIT:-80}
MEM_LIMIT=${MEM_LIMIT:-80}
CPU_LIMIT=${CPU_LIMIT:-80}
URL=${URL:-http://localhost/health}
LOG_FILE=${LOG_FILE:-"$(dirname "$(readlink -f "$0")")/../logs/health.log"}
STATUS=0

mkdir -p "$(dirname "$LOG_FILE")" || { echo "Cannot create log folder" >&2; exit 2; }
command -v curl >/dev/null || { echo "curl is not installed" >&2; exit 2; }

log() { echo "$(date '+%F %T') [$1] $2" | tee -a "$LOG_FILE"; }

check() {  # name value limit
    if (( $2 >= $3 )); then
        log WARN "$1 usage ${2}% (limit ${3}%)"; STATUS=1
    else
        log OK "$1 usage ${2}%"
    fi
}

cpu_sample() {  # prints: total idle
    local _c u n s i w q sq st _r
    read -r _c u n s i w q sq st _r < /proc/stat
    echo "$((u+n+s+i+w+q+sq+st)) $((i+w))"
}

disk=$(df -P / | awk 'NR==2 {print $5}' | tr -d '%')
mem=$(free | awk '/^Mem:/ {printf "%d", ($2-$7)*100/$2}')
read -r t1 i1 <<< "$(cpu_sample)"; sleep 1; read -r t2 i2 <<< "$(cpu_sample)"
cpu=$(( t2 > t1 ? 100 * ((t2-t1) - (i2-i1)) / (t2-t1) : 0 ))

check Disk "$disk" "$DISK_LIMIT"
check Memory "$mem" "$MEM_LIMIT"
check CPU "$cpu" "$CPU_LIMIT"

code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$URL")
if [[ $code == 200 ]]; then
    log OK "App healthy (HTTP $code)"
else
    log WARN "App check failed (HTTP $code)"; STATUS=1
fi

exit $STATUS
