#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/symbol-at-pc.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
export PATH="/opt/unixnu-linux/bin:$PATH"
PC=0xfffffff007276b2c

echo "== nearest symbols below/above the PC =="
llvm-nm --numeric-sort "$K" 2>/dev/null | awk -v pc=$(printf '%d' $PC) '{
  addr=strtonum("0x" $1); if (addr<=pc) last=$0; else if (addr>pc && !done) {print "BEFORE: " last; print "AFTER : " $0; done=1}
}' | head -4
echo
echo "== symbol containing the PC (nm -n, grep window) =="
llvm-nm --numeric-sort "$K" 2>/dev/null | grep -i -B2 -A2 "fffffff007276" | head -20
echo
echo "== disassembly around the loop =="
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff007276ac0 --stop-address=0xfffffff007276b80 "$K" 2>/dev/null | tail -35
echo "SYMBOL_AT_PC_DONE"
