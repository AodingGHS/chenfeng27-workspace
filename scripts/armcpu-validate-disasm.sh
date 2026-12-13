#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-validate-disasm.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
echo "===== panic site around 0xfffffff0059bcfa0 ====="
llvm-objdump -d --start-address=0xfffffff0059bcf40 --stop-address=0xfffffff0059bd040 "$K" 2>&1 | tail -70
echo
echo "===== _validateConfiguration around 0xfffffff005986a80 ====="
llvm-objdump -d --start-address=0xfffffff005986a80 --stop-address=0xfffffff005986e80 "$K" 2>&1 | tail -200
echo "ARMCPU_VALIDATE_DISASM_DONE"
