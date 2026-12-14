#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/orig-entry.log" 2>&1
echo "orig entry at $(date -Iseconds)"
echo
echo "=== original entry tail (lines 316-347) ==="
sed -n '316,347p' "$S/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c"
echo "ORIG_ENTRY_DONE"
