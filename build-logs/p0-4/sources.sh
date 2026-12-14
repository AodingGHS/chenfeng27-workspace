#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/sources.log" 2>&1
echo "sources at $(date -Iseconds)"
echo
echo "=== sizes ==="
du -sh "$B/mu" "$B/mu/Build" "$B/package" "$B/drivers" 2>/dev/null
echo
echo "=== full RamDiskDxe.c ==="
cat "$B/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c"
echo
echo "=== RamDiskDxe.inf ==="
cat "$B/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf"
echo "SOURCES_DONE"
