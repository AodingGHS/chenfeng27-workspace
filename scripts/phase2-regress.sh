#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/phase2-regress.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"

echo "=== unittest ==="
python3 -B -m unittest discover -s ios27 -p 'test_*.py' 2>&1 | tail -3
echo
echo "=== check_sm8635.py (default iPhone) ==="
python3 -B ios27/check_sm8635.py 2>&1 | tail -2
echo "exit=${PIPESTATUS[0]}"
echo
echo "=== check_iphone.py (expect blocked) ==="
python3 -B ios27/check_iphone.py 2>&1 | tail -3
echo "exit=${PIPESTATUS[0]}"
echo
echo "=== check_adt_memory.py (expect pass) ==="
python3 -B ios27/check_adt_memory.py > /dev/null 2>&1
echo "exit=$?"
echo
echo "=== check_selection.py ==="
python3 -B ios27/check_selection.py > /dev/null 2>&1
echo "exit=$?"
echo "PHASE2_REGRESS_DONE"
