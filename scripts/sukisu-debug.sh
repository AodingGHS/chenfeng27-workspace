#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-debug.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== ksud debug subcommands ==="
"$ADB" shell "/data/local/tmp/ksud debug --help" 2>&1 | head -20
echo
echo "=== ksud feature ==="
"$ADB" shell "/data/local/tmp/ksud feature --help" 2>&1 | head -12
"$ADB" shell "/data/local/tmp/ksud feature list" 2>&1 | head -12
echo
echo "=== ksud boot-info on the patched image ==="
"$ADB" shell "/data/local/tmp/ksud boot-info -b /data/local/tmp/patched/kernelsu_patched_20261027_095051.img" 2>&1 | head -20
echo
echo "=== ksud manager ==="
"$ADB" shell "/data/local/tmp/ksud manager --help" 2>&1 | head -12
echo
echo "=== module dirs (root only?) ==="
"$ADB" shell "ls -ld /data/adb /data/adb/ksu /data/adb/modules 2>&1; getprop init.svc.ksud 2>&1; ps -A 2>/dev/null | grep -i -E 'ksud|ksuinit' | head"
echo "SUKISU_DEBUG_DONE"
