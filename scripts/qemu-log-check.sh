#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-log-check.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

L="$HOME/UniXNU/out/qemu/logs/kernel.log"
echo "log: $L"
ls -l "$L" 2>/dev/null
echo "== first lines =="
head -25 "$L" 2>/dev/null
echo "== archive mentions =="
grep -n "archive\|corecrypto\|not found\|failed" "$L" 2>/dev/null | head -20
echo "== tree scripts present? =="
ls "$HOME/UniXNU/out/qemu/tree/scripts" 2>/dev/null | head -30
echo "QEMU_LOG_CHECK_DONE"
