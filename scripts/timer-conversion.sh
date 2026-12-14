#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/timer-conversion.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== hardware_properties / interrupt conversion in devicetree.py ==="
grep -n -B 2 -A 20 'def hardware_properties' "$HOME/UniXNU-fork/scripts/unixnu/devicetree.py" | head -60
echo
echo "=== any interrupt flag masking (0xff / & 0xf / mask) ==="
grep -n -i 'interrupt\|0xff\|mask\|0xf\b' "$HOME/UniXNU-fork/scripts/unixnu/devicetree.py" | head -30
echo "TIMER_CONVERSION_DONE"
