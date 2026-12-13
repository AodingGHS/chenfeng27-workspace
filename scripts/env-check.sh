#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/env-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== memory ==="
free -g | head -2
echo "=== disk ==="
df -h / /tmp | tail -2
echo "=== stack limit ==="
ulimit -s
echo "=== retry with a larger stack ==="
T="$HOME/UniXNU/out/chenfeng/tree"
ulimit -s unlimited 2>/dev/null || ulimit -s 1048576
python3 "$T/scripts/build-arm-driver.py" NativeUfs > /tmp/stack.log 2>&1
echo "rc=$?"
tail -3 /tmp/stack.log
echo "ENV_CHECK_DONE"
