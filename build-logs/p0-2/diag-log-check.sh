#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/diag-log-check.log" 2>&1
L="$W/build-logs/run/uefi-diag.log"
echo "check at $(date -Iseconds)"
ls -l "$L" 2>/dev/null || echo "MISSING $L"
echo
echo "=== line count + module lines ==="
wc -l "$L" 2>/dev/null
grep -c 'Building' "$L" 2>/dev/null
echo
echo "=== module basenames built (unique) ==="
grep -o 'Building [^ ]*\.inf' "$L" 2>/dev/null | sed 's/Building //' | sed 's#.*/##' | sort -u | head -40
echo
echo "=== UniXNU / RamDisk / Sec mentions ==="
grep -o 'UniXNURamDiskDxe\|UniXNULib\|UniXNU\.inf\|Sec\.inf' "$L" 2>/dev/null | sort | uniq -c
echo
echo "=== PACKAGES_PATH line ==="
grep -m1 'PACKAGES_PATH' "$L" 2>/dev/null
echo "DIAG_LOG_CHECK_DONE"
