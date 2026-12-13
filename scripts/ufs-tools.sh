#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-tools.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== llvm-nm / nm / objdump on the host ==="
for t in llvm-nm llvm-objdump nm objdump; do
  p=$(command -v $t 2>/dev/null); echo "  $t -> ${p:-missing}"
done
echo
echo "=== toolchain bin ==="
ls /opt/unixnu-linux/llvm/bin/ 2>/dev/null | head -12
ls /opt/unixnu-linux/bin/ 2>/dev/null | head -8
echo
echo "=== find llvm-nm ==="
find /opt/unixnu-linux -maxdepth 4 -name 'llvm-nm*' 2>/dev/null | head -4
echo
echo "=== kernel + noctf presence ==="
ls -l "$HOME/UniXNU/out/chenfeng/kernel/" 2>/dev/null | head -6
find "$HOME/UniXNU/out/chenfeng/tree/build/xnu" -name '*.noctf' 2>/dev/null | head -3
echo "UFS_TOOLS_DONE"
