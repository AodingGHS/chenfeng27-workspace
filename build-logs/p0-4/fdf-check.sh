#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/fdf-check.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== FDF INF lines ==="
grep -n '^INF\|^APRIORI\|^FILE' "$S/mu/Platforms/Xiaomi/chenfengPkg/chenfeng.fdf" | head -50
echo
echo "=== staging: the Diag dir referenced by the DSC ==="
find "$S/mu/Platforms/Xiaomi/chenfengPkg" -iname '*Diag*' 2>/dev/null | head -5
echo
echo "=== build log: FFS / modules for the storage stack ==="
grep -oE 'GenFfs -t EFI_FV_FILETYPE_[A-Z_]+ -g [0-9A-F-]+ -o [^ ]+' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | sed 's#-o .*/##' | head -30
echo
echo "=== who includes DiskIoDxe / PartitionDxe? ==="
grep -rn 'DiskIoDxe\|PartitionDxe' "$S/mu/Platforms/Xiaomi/chenfengPkg/" 2>/dev/null | head -5
echo "FDF_CHECK_DONE"
