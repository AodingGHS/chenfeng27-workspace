#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault2-symbols.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
PC=0xfffffff0078ecf58
FAR=0xfffffff0071d5718
LR=0xfffffff004ab161c
X16=0xfffffff0078ecf4c
echo "=== nearest symbols ==="
llvm-nm -n --defined-only "$N" 2>/dev/null | awk -v pc=$((PC)) -v far=$((FAR)) -v lr=$((LR)) '
{ addr = strtonum("0x" $1) }
addr <= pc  { pcn = $3; pcv = addr }
addr <= far { farn = $3; farv = addr }
END { printf("pc  %#x -> %s +%#x\n", pc, pcn, pc - pcv);
      printf("far %#x -> %s +%#x\n", far, farn, far - farv) }'
echo
echo "=== segments (for context) ==="
llvm-objdump --macho --segment "$N" 2>/dev/null | grep -E "segname|vmaddr|vmsize" | head -40
echo "FAULT2_SYMBOLS_DONE"
