#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/driver-rest.log" 2>&1
echo "at $(date -Iseconds)"
echo
echo "=== RamDiskDxe.c lines 200-347 ==="
sed -n '200,347p' "$B/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c"
echo
echo "=== mu size without Build/.git/.venv ==="
du -sh --exclude=Build --exclude=.git --exclude=.venv "$B/mu" 2>/dev/null
echo
echo "=== UniXNULib files ==="
ls -l "$B/package/UniXNUPkg/Library/UniXNULib/"*.c "$B/package/UniXNUPkg/Library/UniXNULib/"*.h 2>/dev/null | head -20
echo
echo "=== the app main flow (Main.c) ==="
cat "$B/package/UniXNUPkg/Library/UniXNULib/Main.c" 2>/dev/null | head -120
echo "DRIVER_REST_DONE"
