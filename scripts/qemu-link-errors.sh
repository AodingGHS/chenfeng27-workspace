#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-link-errors.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== undefined symbols in the qemu kernel link =="
grep -n "referenced from\|symbol(s) not found" /tmp/qemu-build4.log 2>/dev/null | head -30
echo
echo "== kernel.log head =="
head -40 "$HOME/UniXNU/out/qemu/logs/kernel.log" 2>/dev/null
echo
echo "== archive step tails =="
for f in "$HOME"/UniXNU/out/qemu/logs/archive-*.log; do
  echo "-- $(basename "$f")"
  tail -4 "$f"
done
echo "QEMU_LINK_ERRORS_DONE"
