#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-cpu-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/UniXNU-chenfeng/scripts"
echo "=== make-chenfeng-adt.py: cpu related ==="
grep -n "cpu\|CPU\|cluster\|compatible\|arm-processor\|state\|l2-cache\|cpu-id" "$D/make-chenfeng-adt.py" | head -60
echo
echo "=== find make-dt.py (armvirt ADT) ==="
find "$HOME" -maxdepth 6 -name 'make-dt.py' -not -path '*/out/*' 2>/dev/null | head
echo
echo "=== board.toml payload section ==="
sed -n '/^\[payload\]/,/^\[/p' "$HOME/UniXNU-chenfeng/board.toml" | head -40
echo "ADT_CPU_INSPECT_DONE"
