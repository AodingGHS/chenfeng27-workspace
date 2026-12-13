#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/kstack-size.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== KERNEL_STACK definitions =="
grep -rn "KERNEL_STACK_SIZE\|KERNEL_STACK_" "$X/osfmk" --include=*.h --include=*.c 2>/dev/null | head -12
echo
echo "== stack size in arm64 machine_routines =="
grep -rn "stack_size\|STACK_SIZE" "$X/osfmk/arm64" --include=*.c --include=*.h 2>/dev/null | head -10
echo "KSTACK_SIZE_DONE"
