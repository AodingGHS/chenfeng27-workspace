#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-su.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== /data/adb tree ==="
"$ADB" shell "ls -l /data/adb/ 2>&1; echo ---; ls -l /data/adb/ksu 2>&1 | head; echo ---; ls -l /data/adb/ksu/bin 2>&1 | head"
echo
echo "=== ksud subcommands ==="
"$ADB" shell "/data/local/tmp/ksud --help" 2>&1 | head -30
echo
echo "=== try su entry points ==="
for p in /data/adb/ksu/bin/su /system/bin/su /debug_ramdisk/su; do
  echo "--- $p"
  "$ADB" shell "ls -l $p 2>&1; $p -c id 2>&1 | head -2"
done
echo
echo "=== ksud su ==="
"$ADB" shell "/data/local/tmp/ksud su -c id" 2>&1 | head -3
echo
echo "=== manager package present? ==="
"$ADB" shell "pm list packages | grep -i -E 'sukisu|kernelsu'" 2>&1
echo "SUKISU_SU_DONE"
