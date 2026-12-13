#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/storage-headers-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
echo "=== storage-abi include tree ==="
find "$T/build/storage-abi/include" -type f | head -20
echo
echo "=== sizes ==="
find "$T/build/storage-abi/include" -type f -printf '%10s %p\n' | sort -n | head -12
echo
echo "=== any other copies of IOBlockStorageDevice.h ==="
find "$HOME/UniXNU" -name 'IOBlockStorageDevice.h' -not -path '*/node_modules/*' 2>/dev/null | head -8
echo
echo "=== TargetConditionals.h head ==="
head -12 "$T/build/storage-abi/include/TargetConditionals.h" 2>/dev/null
echo "STORAGE_HEADERS_CHECK_DONE"
