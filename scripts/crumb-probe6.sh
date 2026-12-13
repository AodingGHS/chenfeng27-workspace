#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe6.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
F="$X/pexpert/pexpert/boot.h"
echo "F=$F"
ls -la "$F"
echo "wc:"; wc -c "$F"
echo "head 40:"; head -40 "$F"
echo "grep test:"; grep -c "" "$F"
echo "grep Video:"; grep -n "Video" "$F" | head -20
echo "CRUMB_PROBE6_DONE"
