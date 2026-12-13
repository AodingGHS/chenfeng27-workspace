#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-runner.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== runner help =="
python3 package/Scripts/qemu-run.py --help 2>&1 | head -40

echo "== run against our ESP =="
timeout 200 python3 package/Scripts/qemu-run.py "$HOME/qemu-esp" \
  --log /tmp/qemu-runner.log --screenshot /tmp/qemu-menu.png \
  --expect 'UNIXNU' --timeout 120 2>&1 | tail -30
echo "rc=$?"
echo "== runner serial log =="
tail -60 /tmp/qemu-runner.log 2>/dev/null | tr -d '\000'
echo "QEMU_RUNNER_DONE $(date)"
