#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/dt-keys.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "$W/scripts/dt-keys.py" 2>&1 | tail -25
echo "DT_KEYS_DONE"
