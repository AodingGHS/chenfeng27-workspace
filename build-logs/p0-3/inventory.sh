#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-3"
mkdir -p "$O"
exec >"$O/inventory.log" 2>&1
echo "inventory at $(date -Iseconds)"
echo
echo "=== build log first lines (the temp repo path) ==="
head -3 "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null
echo
echo "=== the temp repo still on disk? ==="
ls -d /home/sx/chenfeng-local/firstboot.* 2>/dev/null | head -3
B=/home/sx/chenfeng-local/firstboot.G9qMloTC
for p in "$B/mu/Mu_Basecore/MdeModulePkg/Core/Dxe/DxeMain/DxeMain.c" \
         "$B/mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/MdeModulePkg/Core/Dxe/DxeMain/OUTPUT/DxeCore.map" \
         "$B/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c"; do
  if [ -f "$p" ]; then echo "FOUND  $(stat -c%s "$p") B  $p"; else echo "MISSING $p"; fi
done
echo
echo "=== DxeMain.c install call (lines 505-525) ==="
sed -n '505,525p' "$B/mu/Mu_Basecore/MdeModulePkg/Core/Dxe/DxeMain/DxeMain.c" 2>/dev/null
echo
echo "=== DxeCore.map: decompress symbols ==="
grep -n 'UefiDecompress\|gEfiDecompressProtocolGuid' "$B/mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/MdeModulePkg/Core/Dxe/DxeMain/OUTPUT/DxeCore.map" 2>/dev/null | head -10
echo
echo "=== the UefiDecompress library sources in the Mu ==="
find "$B/mu/Mu_Basecore/MdePkg/Library" -maxdepth 2 -iname '*UefiDecompress*' -o -iname 'BaseUefiTiano*' 2>/dev/null | head -10
echo
echo "=== the actual DxeCore.efi built? ==="
find "$B/mu/Build/chenfengPkg" -name 'DxeCore.efi' -o -name 'DxeCore.debug' 2>/dev/null | head -3
echo "INVENTORY_DONE"
