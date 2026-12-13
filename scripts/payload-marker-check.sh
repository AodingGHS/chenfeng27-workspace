#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-marker-check.log"
exec >"$LOG" 2>&1
FB="$W/build-logs/run/payload-fastboot.img"
echo "=== full listing ==="
MTOOLS_SKIP_CHECK=1 mdir -i "$FB" ::/EFI/UniXNU/Payloads 2>&1
echo "=== stat fastboot ==="
MTOOLS_SKIP_CHECK=1 mdir -i "$FB" ::/EFI/UniXNU/Payloads/fastboot 2>&1
echo "=== attrs ==="
MTOOLS_SKIP_CHECK=1 mattrib -i "$FB" ::/EFI/UniXNU/Payloads/* 2>&1
echo "PAYLOAD_MARKER_CHECK_DONE"
