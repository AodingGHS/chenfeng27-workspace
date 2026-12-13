#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sukisu-logcat.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
ADB="/mnt/c/Users/25092/AppData/Local/Android/platform-tools/adb.exe"
echo "=== kernel messages about kernelsu / ksuinit ==="
"$ADB" shell "dmesg 2>/dev/null | grep -i -E 'kernelsu|ksu|init_boot' | tail -20" 2>&1
echo
echo "=== logcat: sukisu / ksud / KernelSU ==="
"$ADB" logcat -d -t 400 2>/dev/null | grep -i -E 'sukisu|kernelsu|ksud|com.sukisu' | tail -25
echo
echo "=== files the kernel module exposes ==="
"$ADB" shell "ls -l /dev/ksu* /sys/kernel/ksu* 2>&1 | head; echo ---; ls -ld /data/adb/ksu 2>&1; ls -l /data/adb/ksu/bin 2>&1 | head -5"
echo
echo "=== manager version / kernel uapi via ksud ==="
"$ADB" shell "/data/local/tmp/ksud kernel info 2>&1 | head -20" 2>&1
echo "SUKISU_LOGCAT_DONE"
