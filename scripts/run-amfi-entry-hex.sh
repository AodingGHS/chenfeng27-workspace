#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-entry-hex.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "$W/scripts/amfi-entry-hex.py"
echo "AMFI_ENTRY_HEX_DONE"
