#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/phase2-debug2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"

echo "=== unittest failures ==="
python3 -B -m unittest discover -s ios27 -p 'test_*.py' 2>&1 | grep -A 8 'FAIL:'
echo
echo "=== check_selection.py error ==="
python3 -B ios27/check_selection.py 2>&1 | tail -15
echo "exit=${PIPESTATUS[0]}"
echo "PHASE2_DEBUG2_DONE"
