#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-locate-call.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
# AppleARMPlatform __TEXT_EXEC = 0xfffffff004984000 .. + 0x3a654
llvm-objdump -d --start-address=0xfffffff004984000 --stop-address=0xfffffff0049be654 "$K" 2>/dev/null \
  | grep -n "4289e45\|4289000" | head -20
echo "---"
echo "(grep for the string page 0xfffffff004289000)"
llvm-objdump -d --start-address=0xfffffff004984000 --stop-address=0xfffffff0049be654 "$K" 2>/dev/null \
  | grep -c "fffffff004289000" || true
echo "ARMCPU_LOCATE_CALL_DONE"
