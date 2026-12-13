#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bzero-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
echo "== does the built kernel still contain dc zva in bzero? =="
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff0079ded30 --stop-address=0xfffffff0079ded90 "$K" 2>/dev/null | tail -20
echo
echo "== is the patch still in the source? =="
grep -c "CHENFENG_NO_ZVA" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/bzero.s" 2>/dev/null
echo
echo "== which bzero objects exist and when were they built =="
find "$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj" -name "bzero*.o" -newermt "-40 minutes" 2>/dev/null | head
echo "BZERO_VERIFY_DONE"
