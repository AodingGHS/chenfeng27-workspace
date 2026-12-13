#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/panic-shot.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

python3 "$W/scripts/qemu-panic-shot.py"
echo "rc=$?"
ls -l "$HOME/panic.ppm" 2>/dev/null
echo "PANIC_SHOT_DONE"
