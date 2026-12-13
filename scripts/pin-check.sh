#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/pin-check.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== where the pin is checked =="
grep -rn "kernelcache_sha256\|does not match the pin" scripts/unixnu/*.py | head -10
echo
echo "== code around the check =="
F=$(grep -rl "does not match the pin" scripts/unixnu/*.py | head -1)
echo "file: $F"
grep -n -B12 -A12 "does not match the pin" "$F"
echo "PIN_CHECK_DONE"
