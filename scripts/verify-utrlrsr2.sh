#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/verify-utrlrsr2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
START=$((0xfffffff007a25670))
END=$((START + 0x4000))
echo "=== stores to 0x5c inside hostBringUp's window ==="
llvm-objdump -d --start-address=$START --stop-address=$END "$K" 2>/dev/null | grep -E '#0x5c' | head -12
echo
echo "=== context around the first 0x5c store ==="
llvm-objdump -d --start-address=$START --stop-address=$END "$K" 2>/dev/null | grep -E -B2 -A2 '#0x5c' | head -20
echo
echo "=== also check 0x60 stores (should only be the reset/stop path) ==="
llvm-objdump -d --start-address=$START --stop-address=$END "$K" 2>/dev/null | grep -E '#0x60\]' | head -8
echo "VERIFY_UTRLRSR2_DONE"
