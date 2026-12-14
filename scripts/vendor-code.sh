#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/vendor-code.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== vendor_boot.py (full, first 140 lines) ==="
sed -n '1,140p' "$F/scripts/unixnu/vendor_boot.py" 2>/dev/null
echo
echo "=== bootimg.py uefi-chunks encoding (110-150) ==="
sed -n '100,150p' "$F/scripts/unixnu/bootimg.py" 2>/dev/null
echo "VENDOR_CODE_DONE"
