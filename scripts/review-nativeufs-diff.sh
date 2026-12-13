#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/review-nativeufs-diff.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
UP="$HOME/chenfeng-local/drivers/ShengUfs-src"
LOC="$HOME/chenfeng-local/drivers/NativeUfs"
diff -u "$UP/NativeUfs.cpp" "$LOC/NativeUfs.cpp"
echo "REVIEW_NATIVEUFS_DIFF_DONE"
