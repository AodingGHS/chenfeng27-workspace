#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/cf-screen.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "$W/scripts/cf-screen.py"
echo "rc=$?"
ls -l "$HOME/cf-panic.ppm" 2>/dev/null
echo "CF_SCREEN_DONE"
