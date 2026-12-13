#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/resolve-extents.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "/mnt/e/新建文件夹 (2)/scripts/resolve-extents.py"
echo "RESOLVE_EXTENTS_DONE"
