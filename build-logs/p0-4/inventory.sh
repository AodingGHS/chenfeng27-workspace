#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
mkdir -p "$O"
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
exec >"$O/inventory.log" 2>&1
echo "inventory at $(date -Iseconds)"
echo
echo "=== snapshot structure + size ==="
du -sh "$B" 2>/dev/null
ls -la "$B"
echo
echo "=== the package layout ==="
find "$B/package/UniXNUPkg" -maxdepth 2 -type d | head -20
echo
echo "=== the driver source length + key functions ==="
wc -l "$B/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c"
grep -n '^[A-Za-z].*(\|^STATIC\|^EFI_STATUS\|^VOID\|^UINT\|^CONST' "$B/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" | head -40
echo
echo "=== Config.c: key functions ==="
grep -n 'UniXNUConfigLoad\|TryVolume\|ApplyRoot\|AddFallbackLoaders\|ConfigError' "$B/package/UniXNUPkg/Library/UniXNULib/Config.c" | head -25
echo
echo "=== the app / UI files ==="
ls -la "$B/package/UniXNUPkg/Library/UniXNULib/" | head -25
ls -la "$B/package/UniXNUPkg/Application/UniXNU/"
echo
echo "=== the menu/countdown implementation ==="
grep -n 'countdown\|timeout\|Timeout\|Rotate\|gBS->Stall\|BootEntry\|RunEntry' "$B/package/UniXNUPkg/Library/UniXNULib/Menu.c" 2>/dev/null | head -15
echo
echo "=== the MR3 page reference ==="
ls -l "$W/ios27/MemoryEdges.inc" 2>/dev/null
head -20 "$W/ios27/MemoryEdges.inc" 2>/dev/null
echo "INVENTORY_DONE"
