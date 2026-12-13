#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/review-diff.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
UP="$HOME/chenfeng-local/drivers/ShengUfs-src"
LOC="$HOME/chenfeng-local/drivers/NativeUfs"
echo "upstream: $(git -C "$UP" rev-parse HEAD 2>/dev/null)"
echo "=== changed files (upstream vs local) ==="
diff -rq "$UP" "$LOC" 2>/dev/null | grep -v '^Only in.*tests' | head -20
echo
echo "=== NativeUfs.cpp diffstat ==="
diff -u "$UP/NativeUfs.cpp" "$LOC/NativeUfs.cpp" 2>/dev/null | grep -c '^[+-]' || true
echo
echo "=== SmmuTakeover.h diff (our takeover) ==="
diff -u "$UP/SmmuTakeover.h" "$LOC/SmmuTakeover.h" 2>/dev/null | head -60
echo "REVIEW_DIFF_DONE"
