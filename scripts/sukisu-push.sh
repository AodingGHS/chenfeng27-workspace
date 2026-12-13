#!/usr/bin/env bash
# Windows adb cannot read /mnt paths: stage the assets under C:\cf\sukisu and push from there.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-push.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$W/out/sukisu"
DST="/mnt/c/cf/sukisu"
mkdir -p "$DST"
cp -f "$SRC"/* "$DST"/
echo "=== staged ==="
ls -l "$DST"
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
WADB='C:\cf\sukisu'
echo
echo "=== push ==="
"$ADB" push "C:\\cf\\sukisu\\ksud-aarch64-linux-android" /data/local/tmp/ksud 2>&1 | tail -2
"$ADB" push "C:\\cf\\sukisu\\lkm-aarch64-android14-6.1_kernelsu.ko" /data/local/tmp/kernelsu.ko 2>&1 | tail -2
"$ADB" push "C:\\cf\\sukisu\\SukiSU_Nova_v3.0.0_35000-arm64-v8a-release.apk" /data/local/tmp/sukisu.apk 2>&1 | tail -2
"$ADB" shell "chmod 755 /data/local/tmp/ksud; ls -l /data/local/tmp/"
echo
echo "=== ksud --help ==="
"$ADB" shell "/data/local/tmp/ksud --help" 2>&1 | head -40
echo
echo "=== ksud boot-patch --help ==="
"$ADB" shell "/data/local/tmp/ksud boot-patch --help" 2>&1 | head -30
echo "SUKISU_PUSH_DONE"
