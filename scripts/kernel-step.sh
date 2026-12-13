#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/kernel-step.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== where the driver lives =="
ls scripts/*.py | head -20
grep -rln "defconfig" scripts/*.py | head -5

echo "== kernel step: what it requires =="
F=$(grep -rl "kernel_sdk\|kernel-sdk" scripts/*.py | head -1)
echo "driver file: $F"
grep -n "kernel_sdk\|defconfig\|prelink\|kernelcache\|xnu" "$F" | head -40
echo "KERNEL_STEP_DONE"
