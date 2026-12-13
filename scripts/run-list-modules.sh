#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/list-modules.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "$W/scripts/list-modules.py" 2>&1 | head -60
echo "LIST_MODULES_DONE"
