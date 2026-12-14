#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/timer-read.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== timer node in sm8635.dtsi ==="
grep -n -B 2 -A 10 'armv8-timer\|interrupt-controller' "$W/device-repos/UniXNU-sm8635-common/dts/sm8635.dtsi" | head -40
echo
echo "=== sm8635 README.md (full) ==="
cat "$W/device-repos/UniXNU-sm8635-common/README.md"
echo
echo "=== what check_sm8635 compares for timer ==="
grep -n 'timer' "$W/ios27/check_sm8635.py"
echo "TIMER_READ_DONE"
