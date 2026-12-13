#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bsd-init-includes.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/bsd/kern/bsd_init.c"
echo "== STARTUP usage / startup.h =="
grep -n "startup.h\|STARTUP(" "$F" | head -10
echo
echo "== first includes =="
grep -n "^#include" "$F" | head -25
echo "BSD_INIT_INCLUDES_DONE"
