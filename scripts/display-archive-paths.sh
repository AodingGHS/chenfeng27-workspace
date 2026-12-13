#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/display-archive-paths.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/UniXNU/out/chenfeng/tree/scripts/build-xnu-4k-baseline.sh"
echo "== display archive references =="
grep -n "display" "$S" | head -30
echo
echo "== KERNEL_EXTRA_ARCHIVES assembly =="
grep -n "KERNEL_EXTRA_ARCHIVES" "$S" | head -20
echo "DISPLAY_ARCHIVE_PATHS_DONE"
