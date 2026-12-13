#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-runner-help.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU-qemu" || exit 1
echo "== run-qemu.py usage =="
python3 scripts/run-qemu.py --help 2>&1 | head -60
echo
echo "== make-qemu-adt.py usage =="
python3 scripts/make-qemu-adt.py --help 2>&1 | head -30
echo "QEMU_RUNNER_HELP_DONE"
