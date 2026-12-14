#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fix-size.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"

echo "=== refresh hardware.dtb reference ==="
python3 -B ios27/refresh_hardware_reference.py 2>&1 | tail -4

echo
echo "=== check_adt_memory ==="
python3 -B ios27/check_adt_memory.py > /dev/null 2>&1 && echo "exit=0" || echo "exit=$?"

echo
echo "=== check_loader_layout (quaternion) ==="
python3 -B ios27/check_loader_layout.py 2>&1 | tail -30
echo "exit=${PIPESTATUS[0]}"
echo "FIX_SIZE_DONE"
