#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/stockbase"
exec >"$O/decompress-driver-search.log" 2>&1
echo "search at $(date -Iseconds)"
echo
echo "=== 1) Mu: any driver that installs gEfiDecompressProtocolGuid ==="
grep -rln 'gEfiDecompressProtocolGuid' "$HOME/mu-silicium/Mu_Basecore" "$HOME/mu-silicium/Common" 2>/dev/null | head -10
echo
echo "=== 2) the usual EDK II driver name ==="
find "$HOME/mu-silicium" -ipath '*DecompressDxe*' -name '*.inf' 2>/dev/null | head -5
find "$HOME/mu-silicium" -iname 'UefiDecompress*' 2>/dev/null | head -5
echo
echo "=== 3) MdeModulePkg Universal dirs (driver candidates) ==="
ls "$HOME/mu-silicium/Mu_Basecore/MdeModulePkg/Universal/" 2>/dev/null | head -30
echo
echo "=== 4) the protocol definition location ==="
grep -rln 'EFI_DECOMPRESS_PROTOCOL\|gEfiDecompressProtocolGuid' "$HOME/mu-silicium/Mu_Basecore/MdePkg/Include" 2>/dev/null | head -5
echo
echo "=== 5) EFI_DECOMPRESS / decompress protocol header ==="
find "$HOME/mu-silicium/Mu_Basecore/MdePkg/Include" -iname '*Decompress*' 2>/dev/null | head -5
echo "DECOMPRESS_DRIVER_SEARCH_DONE"
