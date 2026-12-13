#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe12.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
U="$HOME/UniXNU"
echo "=== audit message sites ==="
grep -rn "Original executable differs\|CHENFENG_PMGR_FULL" "$U/scripts" | head -20
echo
echo "=== pmgr audit script(s) ==="
ls "$U/scripts" | grep -i "pmgr\|audit"
echo "CRUMB_PROBE12_DONE"
