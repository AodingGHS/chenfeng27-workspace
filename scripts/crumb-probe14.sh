#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe14.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
U="$HOME/UniXNU"
L="$HOME/chenfeng-local"
echo "=== CHENFENG_ env uses in UniXNU ==="
grep -rn "CHENFENG_" "$U/scripts" "$U/kits" 2>/dev/null | head -30
echo
echo "=== CHENFENG_ in chenfeng-local ==="
grep -rn "CHENFENG_" "$L" 2>/dev/null | head -30
echo
echo "=== chenfeng-local/drivers tree ==="
find "$L" -maxdepth 3 | head -30
echo
echo "=== audit invocation ==="
grep -rn "amfi-pmgr-contract\|audit_amfi" "$U/scripts" "$U/kits" 2>/dev/null | head
echo "CRUMB_PROBE14_DONE"
