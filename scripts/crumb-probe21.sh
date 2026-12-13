#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe21.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
U="$HOME/UniXNU/patches/xnu"
for p in apple-only-cpu-tunables architectural-timer-entry native-4k-bootstrap-capacity native-smp-secondary; do
  echo "======== $p.patch (start.s hunks) ========"
  awk '/^diff --git/{show = ($0 ~ /arm64\/start\.s/); } show' "$U/$p.patch" | head -40
done
echo "CRUMB_PROBE21_DONE"
