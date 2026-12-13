#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe20.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
B="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837"
F="$B/mach.development.bcm2837.unstripped.noctf"
echo "=== nm around start symbols ==="
llvm-nm --defined-only "$F" 2>/dev/null | grep -iE "_start$|LowResetVectorBase|LowExceptionVectorBase|start_first_cpu|arm_init$|bootstrap_instructions"
echo
echo "=== disassembly at the page of the entry (0xfffffff007424400..0xfffffff0074244b0) ==="
llvm-objdump -d --start-address=0xfffffff007424400 --stop-address=0xfffffff0074244b0 "$F" 2>&1 | tail -40
echo
echo "=== page start 0xfffffff007424000 (LowResetVectorBase?) ==="
llvm-objdump -d --start-address=0xfffffff007424000 --stop-address=0xfffffff007424030 "$F" 2>&1 | tail -10
echo "CRUMB_PROBE20_DONE"
