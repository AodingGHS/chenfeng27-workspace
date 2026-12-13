#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/selection-run.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W" || exit 1
python3 -B ios27/check_selection.py
echo "exit=$?"
echo "=== report ==="
cat build-logs/sm8635/ios-27.0.1-24A446/selection.json 2>/dev/null | head -60
echo "SELECTION_RUN_DONE"
