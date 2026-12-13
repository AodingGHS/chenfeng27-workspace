#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe11.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
U="$HOME/UniXNU"
echo "=== build-xnu-4k-baseline.sh lines 1-130 ==="
sed -n '1,130p' "$U/scripts/build-xnu-4k-baseline.sh"
echo
echo "=== how the tree is created / reused ==="
grep -n "rsync\|copy\|xnu-work\|git apply\|revert\|stamp" "$U/scripts/build-xnu-4k-baseline.sh" | head -40
echo "CRUMB_PROBE11_DONE"
