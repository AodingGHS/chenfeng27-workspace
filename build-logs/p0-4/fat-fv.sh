#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/fat-fv.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== DXE.inc: storage stack entries ==="
grep -n -iE 'Fat|FvSimpleFileSystem|DiskIo|Partition|SimpleFileSystem' "$S/mu/Platforms/Xiaomi/chenfengPkg/Include/DXE.inc" 2>/dev/null | head -15
echo
echo "=== FDF includes ==="
grep -n 'include\|!include' "$S/mu/Platforms/Xiaomi/chenfengPkg/chenfeng.fdf" 2>/dev/null | head -10
echo
echo "=== the build log: Fat.inf / EnhancedFatDxe FFS generated? ==="
grep -c 'EnhancedFatDxe' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null
grep -n 'Fat.inf' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | head -3
echo
echo "=== the FV's FFS entries: which modules made it? (the FDF INF list) ==="
ls "$S/mu/Platforms/Xiaomi/chenfengPkg/Include/" 2>/dev/null
echo "FAT_FV_DONE"
