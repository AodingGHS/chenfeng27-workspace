#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/refresh-ref.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1
python3 -B ios27/refresh_hardware_reference.py
echo "exit=$?"
echo "REFRESH_REF_DONE"
