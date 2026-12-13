#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/aes-path.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/UniXNU/out/qemu/tree/scripts/build-xnu-4k-baseline.sh"
echo "== AES archive references in the kernel build script =="
grep -n "AES\|software-aes\|native-aes" "$S" | head -25
echo
echo "== build-arm-driver.py NativeAES output dir =="
grep -n -A6 "NativeAES" "$HOME/UniXNU/out/qemu/tree/scripts/build-arm-driver.py" | head -30
echo "AES_PATH_DONE"
