#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/audit-src.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/scripts/audit-amfi-pmgr-contract.py"
echo "== head =="
sed -n '1,60p' "$F"
echo
echo "== where the message comes from =="
grep -rn "Original executable differs" "$HOME/UniXNU/out/chenfeng/tree/kits" "$HOME/UniXNU/out/chenfeng/tree/scripts" 2>/dev/null | head -3
echo "AUDIT_SRC_DONE"
