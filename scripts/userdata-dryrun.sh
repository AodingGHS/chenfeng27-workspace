#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/userdata-dryrun.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
cd "$HOME/UniXNU" || exit 1
echo "=== disk space ==="
df -h /home | tail -1
echo
echo "=== dry run ==="
./unixnu build userdata -D "$HOME/UniXNU-chenfeng" --os 17 \
  --ipsw "$HOME/UniXNU/out/ipsw/iPad_Pro_HFR_17.7.11_21H461_Restore.ipsw" --dry-run 2>&1 | tail -25
echo "rc=$?"
echo "USERDATA_DRYRUN_DONE"
