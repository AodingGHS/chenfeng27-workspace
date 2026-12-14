#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/rollback-search.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== cf/restore/ ==="
ls -la "$W/cf/restore/" 2>/dev/null | head -25
echo
echo "=== cf/ tree (top) ==="
ls -la "$W/cf/" 2>/dev/null | head -15
echo
echo "=== stock ROM packages / any vendor_boot.img ==="
find "$W" -maxdepth 3 -iname 'vendor_boot*.img' -not -path '*/out/*' 2>/dev/null | head -15
find "$W" -maxdepth 3 -iname '*.zip' 2>/dev/null | head -10
echo
echo "=== the stock ROM dir candidates ==="
ls -d "$W"/*ROM* "$W"/*rom* "$W"/OS* "$W"/cf/*OS* 2>/dev/null | head -10
echo
echo "=== restore metadata (JSON/scripts) ==="
find "$W/cf" "$W/scripts" -maxdepth 2 -iname '*restore*' -o -iname '*rollback*' 2>/dev/null | head -10
echo "ROLLBACK_SEARCH_DONE"
