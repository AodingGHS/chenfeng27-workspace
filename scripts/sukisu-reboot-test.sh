#!/usr/bin/env bash
# Reboot once and confirm root survives (the LKM is loaded from init_boot_a at boot).
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-reboot-test.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== reboot ==="
"$ADB" reboot 2>&1
sleep 15
"$ADB" wait-for-device
for i in $(seq 1 60); do
  st=$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')
  [ "$st" = "1" ] && break
  sleep 5
done
echo "boot_completed=$("$ADB" shell getprop sys.boot_completed | tr -d '\r')"
echo "slot=$("$ADB" shell getprop ro.boot.slot_suffix | tr -d '\r')"
echo
echo "=== module + root after reboot ==="
"$ADB" shell "grep -i kernelsu /proc/modules; su -c id" 2>&1 | head -4
echo
echo "=== manager state via su ==="
"$ADB" shell "su -c 'ls /data/adb/ksu/bin; cat /data/adb/ksu/version 2>/dev/null; ls /data/adb/modules 2>/dev/null | head'" 2>&1 | head -10
echo "SUKISU_REBOOT_TEST_DONE"
