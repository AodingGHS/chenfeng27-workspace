#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe15.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== CHENFENG_PMGR_FULL anywhere under \$HOME (excluding out/ and docs) ==="
grep -rln "CHENFENG_PMGR_FULL" "$HOME" --exclude-dir=out --exclude-dir=docs --exclude-dir=.git 2>/dev/null | head -20
echo
echo "=== UniXNU-chenfeng/scripts ==="
ls -la "$HOME/UniXNU-chenfeng/scripts" | head -40
echo
echo "=== UniXNU-chenfeng/configs ==="
ls -la "$HOME/UniXNU-chenfeng/configs" | head
echo "CRUMB_PROBE15_DONE"
