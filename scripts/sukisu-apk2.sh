#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-apk2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== packages ==="
"$ADB" shell "pm list packages | grep -i -E 'sukisu|kernelsu|nova'" 2>&1
PKG=$("$ADB" shell "pm list packages | grep -i -E 'sukisu|kernelsu|nova' | head -1" | tr -d '\r' | sed 's/package://')
echo "pkg=$PKG"
if [ -n "$PKG" ]; then
  echo "=== launch ==="
  "$ADB" shell "monkey -p $PKG -c android.intent.category.LAUNCHER 1" 2>&1 | tail -2
  sleep 10
  echo "=== on screen (top activity) ==="
  "$ADB" shell "dumpsys activity activities 2>/dev/null | grep -m 2 'topResumedActivity\\|mResumedActivity'" 2>&1
  echo "=== su ==="
  "$ADB" shell "ls -l /system/bin/su 2>&1; su -c id 2>&1" 2>&1 | head -4
fi
echo "SUKISU_APK2_DONE"
