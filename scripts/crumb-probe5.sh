#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe5.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
F="$X/pexpert/pexpert/boot.h"
echo "=== Video-related symbols ==="
grep -n "Video\|v_baseAddr\|v_rowBytes\|v_depth" "$F" | head -40
echo
echo "=== boot_args struct block ==="
awk '/struct boot_args *\{/,/^} *boot_args/' "$F" | head -80
echo
echo "=== BOOT_LINE_LENGTH / boot_args_t ==="
grep -n "BOOT_LINE_LENGTH\|boot_args_t\|machineType\|deviceTreeP" "$F" | head -20
echo "CRUMB_PROBE5_DONE"
