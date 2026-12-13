#!/usr/bin/env bash
# Patch the stock init_boot with SukiSU's LKM for KMI android14-6.1, on the device with ksud.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
STOCK="$W/out/init_boot_stock.img"
mkdir -p /mnt/c/cf/sukisu
cp -f "$STOCK" /mnt/c/cf/sukisu/init_boot_stock.img
echo "=== stock init_boot ==="
ls -l /mnt/c/cf/sukisu/init_boot_stock.img
sha256sum /mnt/c/cf/sukisu/init_boot_stock.img

echo
echo "=== push stock image ==="
"$ADB" push "C:\\cf\\sukisu\\init_boot_stock.img" /data/local/tmp/init_boot_stock.img 2>&1 | tail -1
"$ADB" shell "mkdir -p /data/local/tmp/patched; ls -l /data/local/tmp/init_boot_stock.img"

echo
echo "=== patch with ksud (init_boot, KMI android14-6.1) ==="
"$ADB" shell "/data/local/tmp/ksud boot-patch -b /data/local/tmp/init_boot_stock.img --partition init_boot --kmi android14-6.1 -m /data/local/tmp/kernelsu.ko -o /data/local/tmp/patched" 2>&1 | tail -20
echo "patch rc=$?"

echo
echo "=== result ==="
"$ADB" shell "ls -l /data/local/tmp/patched/" 2>&1
echo "SUKISU_PATCH_DONE"
