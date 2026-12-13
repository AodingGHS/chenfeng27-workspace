#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-pmgr-hash.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "$W/scripts/compute-amfi-pmgr-hash.py" 2>&1 | tail -12
echo "AMFI_PMGR_HASH_DONE"
