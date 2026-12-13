#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/resolve-cf-extents.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "$W/scripts/resolve-chenfeng-extents.py"
echo "RESOLVE_CF_EXTENTS_DONE"
