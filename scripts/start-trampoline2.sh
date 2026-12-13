#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/start-trampoline2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
NOCTF="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "== start-ish symbols =="
llvm-nm "$NOCTF" 2>/dev/null | grep -i -E " (start|arm_init|_start)$" | head -10
echo
echo "== first instructions of __TEXT_EXEC/__text =="
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff007004000 --stop-address=0xfffffff0070041a0 "$NOCTF" 2>/dev/null | head -60
echo "START_TRAMPOLINE2_DONE"
