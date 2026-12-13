#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe13.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
U="$HOME/UniXNU"
echo "=== audit-amfi-pmgr-contract.py ==="
cat "$U/scripts/audit-amfi-pmgr-contract.py"
echo
echo "=== where it is invoked ==="
grep -rn "audit-amfi-pmgr-contract" "$U" --include='*.sh' --include='*.py' --include='*.toml' | grep -v '/out/' | head
echo "CRUMB_PROBE13_DONE"
