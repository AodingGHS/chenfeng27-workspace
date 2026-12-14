#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 -B ios27/check_display.py
echo "exit=$?"
echo
echo "=== refresh the hardware reference (framebuffer node) ==="
python3 -B ios27/refresh_hardware_reference.py 2>&1 | tail -4
echo "DISPLAY_CHECK_DONE"
