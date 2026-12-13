#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/kernel-log-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

L="$HOME/UniXNU/out/chenfeng/logs/kernel.log"
echo "== size =="
wc -l "$L"
echo "== archive steps =="
grep -n "archive\|corecrypto\|libpthread\|ArmDTPlatform\|ArmCpu" "$L" | head -30
echo "== CRYPTO_ARCHIVE context =="
grep -n -B15 -A6 "CRYPTO_ARCHIVE" "$L" | head -60
echo "== tail 30 =="
tail -30 "$L"
echo "KERNEL_LOG_DONE"
