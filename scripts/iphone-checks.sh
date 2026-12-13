#!/usr/bin/env bash
# Run the four offline checks the device repository documents, in order, and report each exit code.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/iphone-checks.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1
run() {
  local name="$1"; shift
  echo "=== $name ==="
  "$@" 2>&1 | tail -8
  echo "exit=$?"
  echo
}
run "check_iphone.py" python3 -B ios27/check_iphone.py
run "check_memory.py" python3 -B ios27/check_memory.py
run "test_memory.py" python3 -B ios27/test_memory.py -v
run "check_sm8635.py" python3 -B ios27/check_sm8635.py
echo "=== reports ==="
ls -l build-logs/sm8635/ 2>/dev/null | head
echo "IPHONE_CHECKS_DONE"
