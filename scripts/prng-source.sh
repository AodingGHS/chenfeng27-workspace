#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/prng-source.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/prng/prng_random.c"
echo "== guards and init in prng_random.c =="
grep -n "XNU_SOURCE_CORECRYPTO14\|init_prng\|prng_funcs\|prng_ready\|read_random\|self_test" "$F" | head -40
echo
echo "== around read_random =="
grep -n -A20 "^read_random" "$F" | head -40
echo
echo "== any caller of read_random during startup =="
grep -rn "read_random(" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk" --include=*.c | grep -v "prng_random.c" | head -10
echo "PRNG_SOURCE_DONE"
