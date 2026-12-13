#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/toolchain-py.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== scripts/unixnu/toolchain.py =="
sed -n '1,80p' scripts/unixnu/toolchain.py
echo
echo "== who calls kernel_environment =="
grep -rn "kernel_environment\|toolchain" scripts/unixnu/*.py | grep -i "kernel" | head -10
echo "TOOLCHAIN_PY_DONE"
