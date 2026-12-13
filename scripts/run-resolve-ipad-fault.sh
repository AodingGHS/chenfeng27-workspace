#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/resolve-ipad-fault.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "$W/scripts/resolve-extents2.py" 0xfffffff004a92820 0xfffffff004a9e08c 0xfffffff005cf83e8 0xfffffff00707055c
echo "RESOLVE_IPAD_FAULT_DONE"
