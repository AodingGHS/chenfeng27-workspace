#!/usr/bin/env bash
# Pull the patched init_boot (Windows paths for adb.exe), verify, then flash to the active slot.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-flash2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
FB="/mnt/c/cf/platform-tools/fastboot.exe"
WIN_DIR='C:\cf\sukisu'
LOCAL_DIR="/mnt/c/cf/sukisu"

echo "=== pull patched image ==="
NAME=$("$ADB" shell "ls /data/local/tmp/patched/ | head -1" | tr -d '\r')
echo "patched: $NAME"
"$ADB" pull "/data/local/tmp/patched/$NAME" "$WIN_DIR\\init_boot_patched.img" 2>&1 | tail -1
ls -l "$LOCAL_DIR/init_boot_patched.img"

echo
echo "=== compare with stock ==="
sha256sum "$LOCAL_DIR/init_boot_stock.img" "$LOCAL_DIR/init_boot_patched.img"
if cmp -s "$LOCAL_DIR/init_boot_stock.img" "$LOCAL_DIR/init_boot_patched.img"; then
  echo "ERROR: patched image is identical to stock"; exit 1
fi
echo "patched differs from stock (expected)"

echo
echo "=== reboot to bootloader ==="
"$ADB" reboot bootloader || true
sleep 10
for i in $(seq 1 15); do
  if "$FB" devices | grep -q fastboot; then break; fi
  sleep 2
done
"$FB" devices
"$FB" getvar current-slot 2>&1 | head -2 || true

echo
echo "=== flash init_boot_a ==="
"$FB" flash init_boot_a "C:\\cf\\sukisu\\init_boot_patched.img" 2>&1 | tail -4
echo
echo "=== reboot ==="
"$FB" reboot 2>&1 | tail -2
echo "SUKISU_FLASH2_DONE"
