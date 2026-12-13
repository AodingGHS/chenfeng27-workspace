#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-symbols.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
echo "== AMFI-related symbols in the native kernel =="
llvm-nm "$K" 2>/dev/null | grep -i -E "amfi_interface|amfi_register|amfi" | head -15
echo
echo "== PMGR bridge symbols =="
llvm-nm "$K" 2>/dev/null | grep -i -E "sheng_pmgr|pmgr_run" | head -10
echo "AMFI_SYMBOLS_DONE"
