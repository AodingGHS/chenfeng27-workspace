#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/entropy3.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== entropy.c: init + panics =="
grep -n "panic(\|entropy_init\|register_source\|entropy_source" "$X/osfmk/prng/entropy.c" | head -30
echo
echo "== entropy_init body =="
grep -n -A40 "^entropy_init(void)" "$X/osfmk/prng/entropy.c" | head -60
echo "ENTROPY3_DONE"
