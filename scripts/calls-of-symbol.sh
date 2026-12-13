#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
SYM="${1:-_IOKitBSDInit}"
LOG="$W/build-logs/calls-of-$SYM.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "=== calls inside $SYM ==="
llvm-objdump -d --disassemble-symbols="$SYM" "$N" 2>/dev/null | grep -E "bl\s|b\s+0x" | head -80
echo "CALLS_OF_SYMBOL_DONE"
