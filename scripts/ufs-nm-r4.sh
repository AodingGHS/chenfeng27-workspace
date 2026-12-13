#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-nm-r4.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
NM=/usr/bin/llvm-nm
O="$HOME/UniXNU/out/chenfeng/tree/build/native-ufs/NativeUfs.o"
A="$HOME/UniXNU/out/chenfeng/tree/build/sheng-ufs/libShengUfs.a"
echo "=== object symbols ==="
"$NM" "$O" 2>&1 | head -5
echo "total: $("$NM" "$O" 2>/dev/null | wc -l)"
echo "configureVerification:"
"$NM" "$O" 2>/dev/null | grep 'configureVerification' | head -5
echo "ufsReadWindow:"
"$NM" "$O" 2>/dev/null | grep -i 'ufsreadwindow' | head -5
echo
echo "=== archive symbols ==="
"$NM" "$A" 2>&1 | head -3
echo "total: $("$NM" "$A" 2>/dev/null | wc -l)"
"$NM" "$A" 2>/dev/null | grep -c 'configureVerification'
echo "UFS_R4_NM_DONE"
