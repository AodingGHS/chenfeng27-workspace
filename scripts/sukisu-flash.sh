#!/usr/bin/env bash
# Pull the patched init_boot, verify it differs from stock, then flash it to the active slot.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-flash.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
FB="/mnt/c/cf/platform-tools/fastboot.exe"
STAGE="/mnt/c/cf/sukisu"

echo "=== pull patched image ==="
"$ADB" shell "ls /data/local/tmp/patched/" 2>&1
NAME=$("$ADB" shell "ls /data/local/tmp/patched/ | head -1" | tr -d '\r')
echo "patched: $NAME"
"$ADB" pull "/data/local/tmp/patched/$NAME" "$STAGE/init_boot_patched.img" 2>&1 | tail -1
ls -l "$STAGE/init_boot_patched.img"

echo
echo "=== compare with stock ==="
sha256sum "$STAGE/init_boot_stock.img" "$STAGE/init_boot_patched.img"
if cmp -s "$STAGE/init_boot_stock.img" "$STAGE/init_boot_patched.img"; then
  echo "ERROR: patched image is identical to stock"; exit 1
fi
echo "patched image differs from stock (expected)"

echo
echo "=== bootloader ==="
"$ADB" reboot bootloader
sleep 8
for i in 1 2 3 4 5 6 7 8 9 10; do
  if "$FB" devices | grep -q fastboot; then break; fi
  sleep 2
done
"$FB" devices
"$FB" getvar current-slot 2>&1 | head -2
"$FB" getvar unlocked 2>&1 | head -2

echo
echo "=== flash init_boot_a ==="
"$FB" flash init_boot_a "C:\\cf\\sukisu\\init_boot_patched.img" 2>&1 | tail -4
echo
echo "=== reboot ==="
"$FB" reboot 2>&1 | tail -2
echo "SUKISU_FLASH_DONE"
