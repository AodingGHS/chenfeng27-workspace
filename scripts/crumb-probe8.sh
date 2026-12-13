#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe8.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU"
echo "=== unixnu launcher ==="
head -40 unixnu
echo
echo "=== grep xnu-work in the driver ==="
grep -rn "xnu-work" --include='*.py' . | head -20
echo
echo "=== grep patch application (patches/xnu) ==="
grep -rn "patches/xnu\|apply_patch\|git apply" --include='*.py' . | head -20
echo "CRUMB_PROBE8_DONE"
