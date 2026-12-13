#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/armcpu-text.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/drivers/ArmCpu/ArmCpu.cpp"
echo "== grep symbol (tree) =="
grep -n "arm64_platform_sleep_hook" "$F" | head -10
echo
echo "== patch log head =="
head -20 "/mnt/e/新建文件夹 (2)/build-logs/armcpu-patch.log"
echo "ARMCPU_TEXT_DONE"
