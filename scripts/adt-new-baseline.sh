#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-new-baseline.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 -B ios27/check_adt_memory.py 2>&1 | tail -20
echo "exit=${PIPESTATUS[0]}"
echo "ADT_NEW_BASELINE_DONE"
