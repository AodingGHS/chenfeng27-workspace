#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/ipsw-info.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1
./unixnu ipsw info -D "$HOME/UniXNU-peridot" 2>&1 | head -40
echo "rc=$?"

echo "== XNU source size hint: check fetch plan =="
./unixnu fetch -D "$HOME/UniXNU-peridot" --dry-run 2>&1 | head -30
echo "IPSW_INFO_DONE"
