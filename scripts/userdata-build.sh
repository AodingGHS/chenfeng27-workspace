#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/userdata-build.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
cd "$HOME/UniXNU" || exit 1
echo "=== build userdata $(date) ==="
./unixnu build userdata -D "$HOME/UniXNU-chenfeng" --os 17 \
  --ipsw "$HOME/UniXNU/out/ipsw/iPad_Pro_HFR_17.7.11_21H461_Restore.ipsw" 2>&1 | tail -30
echo "rc=$?"
echo "=== outputs ==="
find "$HOME/UniXNU/out/chenfeng" -name 'userdata*' -newermt '-2 hours' 2>/dev/null | head
ls -l "$HOME/UniXNU/out/chenfeng"/*/*/userdata/* 2>/dev/null | head
echo "USERDATA_BUILD_DONE $(date)"
