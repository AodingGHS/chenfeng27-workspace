#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/drivers-sync.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== repo copy (patched?) =="
grep -n "arm64_platform_sleep_hook) (boolean_t)" "$HOME/UniXNU/drivers/ArmCpu/ArmCpu.cpp" | head -3
echo "== tree copy (what is actually compiled) =="
grep -n "arm64_platform_sleep_hook) (boolean_t)" "$HOME/UniXNU/out/chenfeng/tree/drivers/ArmCpu/ArmCpu.cpp" | head -3
echo "== are they the same file? =="
ls -l "$HOME/UniXNU/out/chenfeng/tree/drivers/ArmCpu/ArmCpu.cpp" "$HOME/UniXNU/drivers/ArmCpu/ArmCpu.cpp"
echo "== driver dirs =="
ls "$HOME/UniXNU/drivers" | head -20
echo "DRIVERS_SYNC_DONE"
