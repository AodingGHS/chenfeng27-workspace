#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bzero-zva-check.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/bzero.s"
echo "== remaining dc zva in bzero.s =="
grep -n "dc *zva\|CHENFENG_NO_ZVA\|^ENTRY\|^0:" "$F" | head -20
echo
echo "== the compiled bzero bytes =="
export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff007a1fea0 --stop-address=0xfffffff007a1ff10 "$K" 2>/dev/null | tail -20
echo "BZERO_ZVA_CHECK_DONE"
