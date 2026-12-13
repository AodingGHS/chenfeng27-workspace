#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/platform-power.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU-chenfeng/scripts/build-platform-power.py"
echo "== head of the script =="
sed -n '1,60p' "$F"
echo "PLATFORM_POWER_DONE"
