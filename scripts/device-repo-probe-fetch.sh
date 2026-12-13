#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-repo-probe-fetch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export GIT_TERMINAL_PROMPT=0
cd "$HOME/UniXNU" || exit 1
echo "=== probe defconfig with proxy ==="
timeout 900 ./unixnu defconfig chenfeng27_defconfig -D "$W/device-repos/UniXNU-chenfeng27-probe" 2>&1 | tail -20
echo "exit=$?"
echo
echo "=== status ==="
./unixnu status --json -D "$W/device-repos/UniXNU-chenfeng27-probe" 2>&1 | head -40
echo "exit=$?"
echo "DEVICE_REPO_PROBE_FETCH_DONE"
