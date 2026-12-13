#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gdb-stop.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== gdb present? =="
command -v gdb-multiarch || command -v gdb || echo "gdb MISSING"

echo "== try the official stop helper against our kernel =="
cd "$HOME/UniXNU" || exit 1
timeout 240 python3 scripts/qemu-entry/gdb-stop.py \
  --kernel "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" \
  --esp "$HOME/qemu-esp" \
  --timeout 90 2>&1 | tail -40
echo "rc=$?"
echo "GDB_STOP_DONE $(date)"
