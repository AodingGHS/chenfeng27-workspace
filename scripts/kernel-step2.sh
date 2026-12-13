#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/kernel-step2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== driver module =="
sed -n '1,60p' unixnu
echo "== find the real implementation =="
grep -rn "kernel-sdk\|kernel_sdk" --include=*.py . 2>/dev/null | grep -v "^./out/" | head -15
echo "== modules dir =="
find . -maxdepth 2 -name "*.py" -path "*lib*" | head -20
ls local-tools 2>/dev/null | head
echo "KERNEL_STEP2_DONE"
