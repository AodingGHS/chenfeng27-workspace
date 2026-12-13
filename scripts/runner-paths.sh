#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/runner-paths.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU-qemu/scripts/run-qemu.py"
echo "== path logic in run-qemu.py =="
grep -n "payload\|ROOT\|parents\|package\|kernel\|Build/Out" "$F" | head -30
echo "QEMU_RUNNER_PATHS_DONE"
