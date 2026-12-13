#!/usr/bin/env bash
# Re-run the full offline suite after adding the policy derivation tool and its tests.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/handover-checks2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1

echo "=== 1) unit tests (baseline 25 + new derivation tests) ==="
python3 -B -m unittest discover -s ios27 -p 'test_*.py' 2>&1 | tail -5

echo
echo "=== 2) selection test ==="
python3 -B ios27/check_selection.py > /tmp/selection2.out 2>&1
echo "exit=$?"
python3 -c "import json;d=json.load(open('/tmp/selection2.out'));print('workflow_default_is_target:',d['workflow_default_is_target'])" 2>/dev/null

echo
echo "=== 3) check_ci_identity.py (expect 1) ==="
python3 -B ios27/check_ci_identity.py 2>&1 | tail -4
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== 4) check_adt_memory.py ==="
python3 -B ios27/check_adt_memory.py 2>&1 | tail -3
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== 5) check_iphone.py (expect blocked exit 1) ==="
python3 -B ios27/check_iphone.py 2>&1 | tail -4
echo "exit=${PIPESTATUS[0]}"

echo
echo "=== 6) policy derivation against the real record (pin mismatch expected, exit 1) ==="
python3 -B ios27/derive_prelink_policy.py \
  build-logs/ci-macos/artifacts/unixnu-chenfeng27-logs-1/prelink.log 2>&1 | tail -4
echo "exit=${PIPESTATUS[0]}"
echo "HANDOVER_CHECKS2_DONE"
