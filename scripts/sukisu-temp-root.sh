#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-temp-root.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== temporary-root help ==="
"$ADB" shell "/data/local/tmp/ksud temporary-root --help" 2>&1 | head -20
echo
echo "=== try it ==="
"$ADB" shell "/data/local/tmp/ksud temporary-root" 2>&1 | head -15
echo
echo "=== post-fs-data / boot-completed as root? ==="
"$ADB" shell "/data/local/tmp/ksud post-fs-data" 2>&1 | head -5
echo
echo "=== check su again ==="
"$ADB" shell "ls -l /system/bin/su 2>&1; su -c id 2>&1" 2>&1 | head -3
echo "SUKISU_TEMP_ROOT_DONE"
