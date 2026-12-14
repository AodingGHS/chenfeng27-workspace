#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/restore-script.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== scripts/restore-android.ps1 (existing restore flow) ==="
cat "$W/scripts/restore-android.ps1" 2>/dev/null | head -60
echo
echo "=== OTA zip contents (vendor_boot?) ==="
unzip -l "$W/chenfeng-ota_full-OS3.0.310.0.WNJCNXM-user-16.0-d4b8d0785d.zip" 2>/dev/null | grep -iE 'vendor_boot|payload|\.img|\.bin' | head -15
echo
echo "=== context-from-phone dir ==="
ls -la "$W/context-from-phone/" 2>/dev/null | head -15
echo "RESTORE_SCRIPT_DONE"
