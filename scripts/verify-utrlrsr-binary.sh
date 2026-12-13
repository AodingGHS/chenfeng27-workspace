#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/verify-utrlrsr-binary.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
ls -l "$K"
echo "=== symbols of interest ==="
llvm-nm "$K" 2>/dev/null | grep -i -E 'hostStartQueue|hostStopQueue|hostBringUp' | head -5
echo
SYM=$(llvm-nm "$K" 2>/dev/null | awk '/hostStartQueue/ {print $1; exit}')
echo "hostStartQueue at: $SYM"
if [ -n "$SYM" ]; then
  START=$((16#$SYM))
  END=$((START + 0x200))
  echo "=== disassembling 0x$(printf %x $START)..0x$(printf %x $END) ==="
  llvm-objdump -d --start-address=$START --stop-address=$END "$K" 2>/dev/null | grep -E 'str|ldr|ret' | head -25
fi
echo "VERIFY_UTRLRSR_DONE"
