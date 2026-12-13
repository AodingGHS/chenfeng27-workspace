#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-register-prologue.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
llvm-objdump -d --start-address=0xfffffff0078ecf4c --stop-address=0xfffffff0078ecf90 "$N" 2>&1 | head -30
echo "AMFI_REGISTER_PROLOGUE_DONE"
