#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe7.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
for f in pexpert/pexpert/machine/boot.h pexpert/pexpert/arm64/boot.h; do
  echo "================ $f ================"
  cat "$X/$f"
done
echo "CRUMB_PROBE7_DONE"
