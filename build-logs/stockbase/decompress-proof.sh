#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/stockbase"
exec >"$O/decompress-proof.log" 2>&1
echo "proof at $(date -Iseconds)"
echo
echo "=== 1) chenfeng.dsc [Components] full list ==="
python3 - <<'PY'
import re
from pathlib import Path
t = Path('/mnt/e/新建文件夹 (2)/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/chenfeng.dsc').read_text(errors='replace')
m = re.search(r'\[Components[^\]]*\](.*?)(?=^\[|\Z)', t, re.S | re.M)
print(m.group(1) if m else 'NOT FOUND')
PY
echo
echo "=== 2) DSC search for a standard Decompress driver ==="
grep -n -iE 'DecompressDxe|UefiDecompress|LzmaDecompress|BrotliDecompress' "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/chenfeng.dsc" 2>/dev/null || echo "  none in the DSC"
echo
echo "=== 3) does the Mu have a DecompressDxe driver source? ==="
find "$HOME/mu-silicium/Mu_Basecore" "$HOME/mu-silicium/Common" -iname '*Decompress*Dxe*' -o -iname '*Decompress*.inf' 2>/dev/null | grep -iE 'dsc|inf' | head -10
echo
echo "=== 4) FDF: which drivers go into the firmware volume ==="
grep -n -iE 'Decompress|UniXNU|DarwinBoot|Fat\.inf' "$W/chenfeng-mu/Platforms/Xiaomi/chenfengPkg/chenfeng.fdf" 2>/dev/null | head -20
echo
echo "=== 5) build log: any DecompressDxe module built? ==="
grep -o 'Building \.\.\. [^ ]*\.inf' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null | sed 's/.*\///' | grep -i 'DecompressDxe\|UefiDecompressDxe' || echo "  no DecompressDxe built"
echo
echo "=== 6) the driver's raw vs packed paths (source lines) ==="
grep -n 'UNXNFAT1\|gEfiDecompressProtocolGuid\|CopyMem (Buffer, mRamBase' "$HOME/UniXNU/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" 2>/dev/null
echo "DECOMPRESS_PROOF_DONE"
