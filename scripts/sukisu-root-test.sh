#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-root-test.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== su test (may now be granted) ==="
"$ADB" shell "su -c id" 2>&1 | head -3
echo
echo "=== whoami through su ==="
"$ADB" shell "su -c 'cat /proc/modules | grep kernelsu; ls /data/adb/ksu/bin'" 2>&1 | head -8
echo
echo "=== back to the manager home page and screenshot ==="
"$ADB" shell "input keyevent KEYCODE_BACK" 2>&1
sleep 2
"$ADB" shell "screencap -p /sdcard/ksu2.png" 2>&1
"$ADB" pull /sdcard/ksu2.png "C:\\cf\\sukisu\\screen2.png" 2>&1 | tail -1
ls -l /mnt/c/cf/sukisu/screen2.png
echo "SUKISU_ROOT_TEST_DONE"
