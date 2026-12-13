#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-nm-r2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
O="$HOME/UniXNU/out/chenfeng/tree/build/native-ufs/NativeUfs.o"
A="$HOME/UniXNU/out/chenfeng/tree/build/sheng-ufs/libShengUfs.a"
ls -l "$O" "$A" 2>/dev/null
echo
echo "=== nm on the object ==="
/opt/unixnu-linux/bin/llvm-nm "$O" 2>&1 | head -10
echo "count: $(/opt/unixnu-linux/bin/llvm-nm "$O" 2>/dev/null | wc -l)"
echo "configureVerification: $(/opt/unixnu-linux/bin/llvm-nm "$O" 2>/dev/null | grep -c configureVerification)"
echo
echo "=== nm on the archive ==="
/opt/unixnu-linux/bin/llvm-nm "$A" 2>&1 | head -6
echo "count: $(/opt/unixnu-linux/bin/llvm-nm "$A" 2>/dev/null | wc -l)"
echo "configureVerification: $(/opt/unixnu-linux/bin/llvm-nm "$A" 2>/dev/null | grep -c configureVerification)"
echo "UFS_R2_NM_DONE"
