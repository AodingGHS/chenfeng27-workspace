#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/panic-symbols.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
echo "== symbols mentioning debug/panic buffers =="
llvm-nm "$K" 2>/dev/null | grep -i -E "debug_buf|paniclog|msgbuf|panic_buf|printf_buf|cons_buf" | head -20
echo
echo "== kernel_base / version symbols =="
llvm-nm "$K" 2>/dev/null | grep -E " (kernel_base|version|_kdp_)" | head -10
echo
echo "== count of symbols total =="
llvm-nm "$K" 2>/dev/null | wc -l
echo "PANIC_SYMBOLS_DONE"
