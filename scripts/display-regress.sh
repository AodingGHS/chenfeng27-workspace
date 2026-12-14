#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-regress.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"

echo "=== check_sm8635.py ==="
python3 -B ios27/check_sm8635.py > /dev/null 2>&1 && echo "exit 0" || echo "exit NON-ZERO"
echo
echo "=== check_adt_memory.py ==="
python3 -B ios27/check_adt_memory.py > /dev/null 2>&1 && echo "exit 0" || echo "exit NON-ZERO"
echo
echo "=== check_selection.py ==="
python3 -B ios27/check_selection.py > /dev/null 2>&1 && echo "exit 0" || echo "exit NON-ZERO"
echo
echo "=== check_display.py ==="
python3 -B ios27/check_display.py > /dev/null 2>&1 && echo "exit 0" || echo "exit NON-ZERO"
echo
echo "=== unittest ==="
python3 -B -m unittest discover -s ios27 -p 'test_*.py' 2>&1 | tail -3
echo "DISPLAY_REGRESS_DONE"
