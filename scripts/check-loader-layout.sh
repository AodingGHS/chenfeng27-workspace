#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/check-loader-layout.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 -B ios27/check_loader_layout.py
echo "exit=$?"
echo "CHECK_LOADER_LAYOUT_DONE"
