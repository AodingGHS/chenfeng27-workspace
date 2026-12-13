#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-screen.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== wake + launch manager ==="
"$ADB" shell "input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard" 2>&1 | tail -2
"$ADB" shell "am start -n com.sukisu.nova/.MainActivity" 2>&1 | head -5
sleep 6
echo
echo "=== screenshot ==="
"$ADB" exec-out screencap -p > /mnt/c/cf/sukisu/screen.png 2>/dev/null
ls -l /mnt/c/cf/sukisu/screen.png
echo
echo "=== current focus ==="
"$ADB" shell "dumpsys window 2>/dev/null | grep -m 3 'mCurrentFocus\\|mFocusedApp'" 2>&1
echo "SUKISU_SCREEN_DONE"
