#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/kernel-py.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== kernel.py 60-170 =="
sed -n '60,170p' scripts/unixnu/kernel.py
echo
echo "== SDK references in kernel.py =="
grep -n "sdk\|SDKROOT\|iphoneos" scripts/unixnu/kernel.py | head -30
echo "KERNEL_PY_DONE"
