#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/meta-header-copy.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
SRC="$T/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/pexpert/DEVELOPMENT/meta_features.h"
echo "source: $SRC"
ls -l "$SRC" 2>&1
cp -f "$SRC" "$T/meta_features.h"
ls -l "$T/meta_features.h"
echo
echo "=== retest the wrapper ==="
cd "$T" || exit 1
bash scripts/build-native-ufs.sh > /tmp/wrap3.log 2>&1
echo "rc=$?"
head -4 /tmp/wrap3.log
grep -n 'error:' /tmp/wrap3.log | head -4
ls -l "$T/build/sheng-ufs/libShengUfs.a" 2>/dev/null
echo "META_HEADER_COPY_DONE"
