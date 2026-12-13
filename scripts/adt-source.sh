#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-source.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
G="$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py"
echo "=== chosen construction ==="
grep -n "chosen = node\|return node\|\], \[chosen\|def node" "$G"
echo
echo "=== the chosen block (with line numbers) ==="
awk 'NR>=240 && NR<=300 {printf "%d: %s\n", NR, $0}' "$G"
echo
echo "=== root node ==="
awk 'NR>=320 && NR<=350 {printf "%d: %s\n", NR, $0}' "$G"
echo "ADT_SOURCE_DONE"
