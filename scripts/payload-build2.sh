#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-build2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1

echo "== build payload $(date) =="
./unixnu build payload -D "$DEV" -j 16 2>&1 | tail -40
echo "PAYLOAD_RC=${PIPESTATUS[0]}"

echo "== outputs =="
find "$HOME/UniXNU/out" -maxdepth 6 -name "*.img" -newermt "-2 hours" 2>/dev/null | head -10
ls -l "$HOME/UniXNU/out/chenfeng/payload" 2>/dev/null
echo "PAYLOAD_BUILD2_DONE $(date)"
