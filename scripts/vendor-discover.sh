#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/vendor-discover.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== search vendor_boot / ramdisk_compression / uefi-chunks across the fork ==="
grep -rln 'vendor_boot\|ramdisk_compression\|uefi-chunks\|uefi_chunks' "$F/scripts" 2>/dev/null | head -10
echo
echo "=== vendor_boot references (context) ==="
grep -rn 'vendor_boot\|ramdisk_compression\|uefi-chunks' "$F/scripts/unixnu"/*.py 2>/dev/null | head -25
echo
echo "=== payload.py ADT + kernel args section (200-300) ==="
sed -n '200,300p' "$F/scripts/unixnu/payload.py" 2>/dev/null
echo "VENDOR_DISCOVER_DONE"
