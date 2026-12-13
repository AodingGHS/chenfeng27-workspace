#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/entropy2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== where entropy_init lives =="
grep -rln "entropy_init" "$X" 2>/dev/null | head -5
echo
F=$(grep -rln "entropy_init" "$X" 2>/dev/null | head -1)
echo "file: $F"
[ -n "$F" ] && grep -n -B8 -A30 "entropy_init" "$F" | head -70
echo "ENTROPY2_DONE"
