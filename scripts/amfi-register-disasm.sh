#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-register-disasm.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "=== _amfi_interface_register (0xfffffff0078ecf4c) ==="
llvm-objdump -d --start-address=0xfffffff0078ecf4c --stop-address=0xfffffff0078ecfd0 "$N" 2>&1 | tail -30
echo
echo "=== who calls it (kernel side) ==="
llvm-nm --defined-only "$N" 2>/dev/null | grep -i "amfi_interface_register" | head
echo
echo "=== __DATA_CONST protection sites in pmap ==="
grep -rn "DATA_CONST\|data_const" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm/pmap/pmap.c" | head -10
echo "AMFI_REGISTER_DISASM_DONE"
