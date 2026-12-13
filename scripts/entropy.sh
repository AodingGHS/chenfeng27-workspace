#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/entropy.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== entropy_init source and its panic path =="
grep -rn "entropy_init" "$X/bsd/dev/random.c" 2>/dev/null | head -5
echo
grep -n -B6 -A25 "^entropy_init" "$X/bsd/dev/random.c" 2>/dev/null | head -60
echo
echo "== panic strings in random.c =="
grep -n "panic(" "$X/bsd/dev/random.c" 2>/dev/null | head -10
echo "ENTROPY_DONE"
