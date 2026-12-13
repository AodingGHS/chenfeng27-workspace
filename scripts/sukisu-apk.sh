#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-apk.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
APK='C:\cf\sukisu\SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk'
echo "=== install ==="
"$ADB" install -r -g "$APK" 2>&1 | tail -3
echo
echo "=== package name ==="
PKG=$("$ADB" shell "pm list packages | grep -i -E 'sukisu|kernelsu|nova' | head -1" | tr -d '\r' | sed 's/package://')
echo "pkg=$PKG"
echo
if [ -n "$PKG" ]; then
  echo "=== launch once ==="
  "$ADB" shell "monkey -p $PKG -c android.intent.category.LAUNCHER 1" 2>&1 | tail -3
  sleep 8
  echo
  echo "=== after launch: su and module state ==="
  "$ADB" shell "ls -l /system/bin/su 2>&1; grep -i kernelsu /proc/modules; ls /data/adb/ksu/bin 2>&1"
  echo
  echo "=== su test ==="
  "$ADB" shell "su -c id" 2>&1 | head -3
fi
echo "SUKISU_APK_DONE"
