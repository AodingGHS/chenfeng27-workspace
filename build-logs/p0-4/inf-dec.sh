#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
exec >"$O/inf-dec.log" 2>&1
echo "inf/dec at $(date -Iseconds)"
echo
echo "=== UniXNUPkg.dec ==="
cat "$S/package/UniXNUPkg/UniXNUPkg.dec" 2>/dev/null
echo
echo "=== UniXNULib.inf ==="
cat "$S/package/UniXNUPkg/Library/UniXNULib/UniXNULib.inf"
echo
echo "=== the app INF (UniXNU.inf) ==="
cat "$S/package/UniXNUPkg/Application/UniXNU/UniXNU.inf"
echo
echo "=== the driver INF (UniXNURamDiskDxe.inf) ==="
cat "$S/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.inf"
echo "INF_DEC_DONE"
