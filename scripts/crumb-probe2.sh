#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "=== xnu-work top ==="
ls "$X"
echo
echo "=== pexpert headers in xnu-work ==="
find "$X/osfmk/pexpert" -name '*.h' 2>/dev/null | head -30
echo
echo "=== boot.h candidates in xnu-work ==="
find "$X" -name 'boot.h' 2>/dev/null | head -20
echo
echo "=== start.s: first 120 lines ==="
sed -n '1,120p' "$X/osfmk/arm64/start.s"
echo "CRUMB_PROBE2_DONE"
