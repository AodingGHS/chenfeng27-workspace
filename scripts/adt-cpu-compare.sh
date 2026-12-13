#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-cpu-compare.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
Q="$HOME/UniXNU/scripts/qemu-entry/make-dt.py"
D="$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py"
echo "=== QEMU make-dt.py: cpu section ==="
grep -n "cpu\|cluster\|compatible\|reg\b\|state\|l2-cache\|cpu-id\|timebase" "$Q" | head -50
echo
echo "=== QEMU make-dt.py: the cpus builder body ==="
awk '/def .*cpu|def cpus|cpus = |cpu_nodes|for .*cpu/' "$Q" | head -30
echo
echo "=== device CPU_TYPES / cpu_compatible / cpu_nodes ==="
sed -n '60,160p' "$D"
echo "ADT_CPU_COMPARE_DONE"
