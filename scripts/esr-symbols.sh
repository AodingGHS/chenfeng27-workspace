#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/esr-fault.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
echo "== exception vector symbols =="
llvm-nm "$K" 2>/dev/null | grep -i -E "sleh|sync_exc|exception_vector|ExcVector|_arm64_" | head -20
echo
echo "== debug buffer symbols =="
llvm-nm "$K" 2>/dev/null | grep -i "debug_buf\|paniclog" | head -10
echo "ESR_FAULT_SYMBOLS_DONE"
