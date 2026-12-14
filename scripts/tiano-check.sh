#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/tiano-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== find the built TianoCompress binary ==="
for p in /home/sx/mu-silicium/Mu_Basecore/BaseTools/Source/C/bin/TianoCompress \
         /home/sx/mu-silicium/Mu_Basecore/BaseTools/Bin/Win32/TianoCompress.exe \
         /home/sx/mu-silicium/Mu_Basecore/BaseTools/Bin/Linux-x86/TianoCompress; do
  [ -f "$p" ] && echo "FOUND: $p" && ls -l "$p"
done
echo
echo "=== test the wrapper ==="
/home/sx/mu-silicium/Mu_Basecore/BaseTools/BinWrappers/PosixLike/TianoCompress --help 2>&1 | head -8
echo "rc=$?"
echo
echo "=== test compress a small file ==="
dd if=/dev/zero of=/tmp/tiano-test.bin bs=1M count=2 2>/dev/null
/home/sx/mu-silicium/Mu_Basecore/BaseTools/BinWrappers/PosixLike/TianoCompress -e --uefi -o /tmp/tiano-test.out /tmp/tiano-test.bin 2>&1 | tail -3
ls -l /tmp/tiano-test.bin /tmp/tiano-test.out 2>/dev/null
echo "TIANO_CHECK_DONE"
