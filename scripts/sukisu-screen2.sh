#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-screen2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== resolve launcher activity ==="
"$ADB" shell "cmd package resolve-activity --brief com.sukisu.nova" 2>&1 | tail -3
echo
echo "=== screen state ==="
"$ADB" shell "dumpsys power 2>/dev/null | grep -m 2 'mWakefulness\\|Display Power'" 2>&1
"$ADB" shell "input keyevent KEYCODE_WAKEUP" 2>&1
sleep 2
echo
echo "=== launch via monkey ==="
"$ADB" shell "monkey -p com.sukisu.nova -c android.intent.category.LAUNCHER 1" 2>&1 | tail -2
sleep 8
echo
echo "=== screenshot via file ==="
"$ADB" shell "screencap -p /sdcard/ksu.png" 2>&1
"$ADB" shell "ls -l /sdcard/ksu.png" 2>&1
"$ADB" pull /sdcard/ksu.png "C:\\cf\\sukisu\\screen.png" 2>&1 | tail -1
ls -l /mnt/c/cf/sukisu/screen.png
echo
echo "=== focus ==="
"$ADB" shell "dumpsys activity activities 2>/dev/null | grep -m 2 'topResumedActivity\\|ResumedActivity'" 2>&1
echo "SUKISU_SCREEN2_DONE"
