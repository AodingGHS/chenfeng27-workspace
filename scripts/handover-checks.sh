#!/usr/bin/env bash
# Reproduce the handover's section 5 offline checks after this session's changes.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/handover-checks.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1

echo "=== 1) selection test (new) ==="
python3 -B ios27/check_selection.py > /tmp/selection.out 2>&1
echo "exit=$?"
python3 -c "import json;d=json.load(open('/tmp/selection.out'));print('workflow_default_is_target:',d['workflow_default_is_target']);print('negative:',d['negative'])" 2>/dev/null

echo
echo "=== 2) unittest discover ios27 ==="
python3 -B -m unittest discover -s ios27 -p 'test_*.py' 2>&1 | tail -5

echo
echo "=== 3) check_ci_identity.py (historical iPad log; 1 expected) ==="
python3 -B ios27/check_ci_identity.py 2>&1 | tail -6
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== 4) check_adt_memory.py ==="
python3 -B ios27/check_adt_memory.py 2>&1 | tail -8
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== 5) check_iphone.py (strict check; blocked expected) ==="
python3 -B ios27/check_iphone.py 2>&1 | tail -8
echo "exit=${PIPESTATUS[0]}"
echo "HANDOVER_CHECKS_DONE"
