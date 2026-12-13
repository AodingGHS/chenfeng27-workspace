#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== wait for Android ==="
"$ADB" wait-for-device
for i in $(seq 1 60); do
  state=$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')
  [ "$state" = "1" ] && break
  sleep 5
done
echo "boot_completed=$("$ADB" shell getprop sys.boot_completed | tr -d '\r')"
echo "slot=$("$ADB" shell getprop ro.boot.slot_suffix | tr -d '\r')"
echo "kernel=$("$ADB" shell uname -a | tr -d '\r')"
echo
echo "=== kernelsu module loaded? ==="
"$ADB" shell "grep -i kernelsu /proc/modules 2>/dev/null; lsmod 2>/dev/null | grep -i kernelsu; ls -l /data/adb/ksu 2>/dev/null | head"
echo
echo "=== su present? ==="
"$ADB" shell "which su; ls -l /system/bin/su /system/xbin/su 2>/dev/null; id"
echo
echo "=== try root through ksud ==="
"$ADB" shell "/data/local/tmp/ksud --version" 2>&1 | head -3
"$ADB" shell "/data/local/tmp/ksud get-su-path" 2>&1 | head -3
"$ADB" shell "su -c id" 2>&1 | head -3
echo "SUKISU_VERIFY_DONE"
