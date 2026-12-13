#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/shengufs-fetch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
echo "=== revision pinned in components.toml ==="
grep -n -A8 'id = "ShengUfs"' /home/sx/UniXNU/components.toml 2>/dev/null | head -12
echo
echo "=== network test ==="
timeout 30 git ls-remote https://github.com/UniXNU/ShengUfs.git HEAD 2>&1 | head -3
echo "rc=$?"
echo "SHENGUFS_FETCH_PROBE_DONE"
