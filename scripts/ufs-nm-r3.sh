#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-nm-r3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
NM=/opt/unixnu-linux/llvm/bin/llvm-nm
O="$HOME/UniXNU/out/chenfeng/tree/build/native-ufs/NativeUfs.o"
A="$HOME/UniXNU/out/chenfeng/tree/build/sheng-ufs/libShengUfs.a"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
echo "nm: $NM"
"$NM" --version 2>&1 | head -2
echo
echo "=== object: configureVerification / ufsReadWindow ==="
"$NM" "$O" 2>/dev/null | grep -i 'configureVerification\|ufsReadWindow' | head -6
echo "defined/undefined counts:"
"$NM" "$O" 2>/dev/null | grep -ci ' configureVerification\| ufsReadWindow' || true
echo
echo "=== archive ==="
"$NM" "$A" 2>/dev/null | grep -i 'configureVerification' | head -4
echo
echo "=== linked kernel (prelinked fileset) ==="
ls -l "$K" 2>/dev/null
"$NM" "$K" 2>/dev/null | grep -ci 'nativeufs'
echo
echo "=== noctf ==="
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
ls -l "$N" 2>/dev/null
"$NM" "$N" 2>/dev/null | grep -ci 'nativeufs'
echo "UFS_R3_NM_DONE"
