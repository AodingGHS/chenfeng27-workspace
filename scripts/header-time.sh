#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/header-time.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
echo "=== storage-abi include ==="
ls -l --time-style=+%m-%d_%H:%M "$T/build/storage-abi/include/" 2>/dev/null | head -8
echo "=== iokit DEVELOPMENT ==="
ls -l --time-style=+%m-%d_%H:%M "$T/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/DEVELOPMENT/" 2>/dev/null | head -8
echo "=== what does the driver include ==="
grep -n '#include' "$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp" | head -20
echo "HEADER_TIME_DONE"
