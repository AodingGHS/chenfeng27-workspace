#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipsw-20h392-check.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== cached 20H392 files =="
ls -l "$HOME/UniXNU/out/ipsw/20H392/" 2>/dev/null | head -10
echo
echo "== ipsw info for the 20H392 restore =="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
./unixnu ipsw info -D "$HOME/UniXNU-chenfeng" 2>&1 | head -25
echo "IPSW_20H392_CHECK_DONE"
