#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/memory-data.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "===== check_mr3.py measure_mr3 ====="
sed -n '1,120p' "$W/ios27/check_mr3.py" 2>/dev/null
echo
echo "===== MR2 result.json (reserved regions) ====="
cat "$W/build-logs/sm8635/mr2/result.json" 2>/dev/null | head -120
echo
echo "===== continuous_memory.py measure() ====="
grep -n -A 40 'def measure' "$W/ios27/continuous_memory.py" 2>/dev/null | head -60
echo "MEMORY_DATA_DONE"
