#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/stall-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "=== stall constants ==="
sed -n '575,596p' "$X/osfmk/kern/debug.h"
echo
echo "=== chosen node in the ADT generator ==="
grep -n -A14 "chosen = node" "$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py" | head -30
echo "STALL_INSPECT_DONE"
