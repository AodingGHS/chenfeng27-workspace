#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-install.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== ksud install ==="
"$ADB" shell "/data/local/tmp/ksud install" 2>&1 | tail -15
echo "rc=$?"
echo
echo "=== su now? ==="
"$ADB" shell "ls -l /system/bin/su 2>&1; su -c id 2>&1" 2>&1 | head -4
echo
echo "=== ksud kernel subcommands ==="
"$ADB" shell "/data/local/tmp/ksud kernel --help" 2>&1 | head -15
echo
echo "=== ksud version level ==="
"$ADB" shell "/data/local/tmp/ksud --version" 2>&1 | head -2
echo "SUKISU_INSTALL_DONE"
