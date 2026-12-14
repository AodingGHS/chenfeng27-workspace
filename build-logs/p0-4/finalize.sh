#!/usr/bin/env bash
# P0-4: output the diagnostic image + verify the FV packaging + P0-1 originals.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
LOG="$O/finalize.log"
exec >"$LOG" 2>&1
cd "$W"
echo "finalize at $(date -Iseconds)"
echo
echo "=== 1) output the diagnostic image (versioned if it exists) ==="
OUT="$W/out/Mu-chenfeng-p04-diag.img"
if [ -e "$OUT" ]; then
  OUT="$W/out/Mu-chenfeng-p04-diag-$(date +%H%M%S).img"
fi
cp -f "$S/mu/Mu-chenfeng.img" "$OUT"
ls -l "$OUT"
sha256sum "$OUT"
echo "OUTPUT=$OUT"
echo
echo "=== 2) image packaging (Android boot img) ==="
python3 - "$OUT" <<'PY'
import gzip, struct, sys
from pathlib import Path
p = Path(sys.argv[1])
d = p.read_bytes()
print('bytes:', len(d), 'magic:', d[:8])
ks, = struct.unpack_from('<I', d, 8)
print('kernel(gz) bytes:', ks, ' dtb bytes:', len(d) - 4096 - ks)
plain = gzip.decompress(d[4096:4096+ks])
print('decompressed shim+fv:', len(plain), ' shim magic:', plain[56:60])
print('shim header(base,size):', struct.unpack_from('<QQ', plain, 8))
# BootShim.bin is the shim; the FD follows
shim = len(plain) - 0x300000
print('FD size:', 0x300000, ' shim size:', shim)
PY
echo
echo "=== 3) FV modules: the new driver and app built into the firmware ==="
grep -oE 'GenFfs -t EFI_FV_FILETYPE_[A-Z_]+ -g [0-9A-F-]+ -o [^ ]*(UniXNURamDiskDxe|UniXNU|DarwinBoot)[^ ]*' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | sed 's#.*/##' | head -10
echo "--- built modules in this build log:"
grep -o 'Building \.\.\. [^ ]*\.inf' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | sed 's/.*\///' | sort -u | grep -iE 'DarwinBoot|UniXNURamDiskDxe|UniXNU\.inf|UniXNUDxe|Fat\.inf|DiskIo|Partition' | head -10
echo
echo "=== 4) DxeCore.map still contains the decompress provider (unchanged core) ==="
grep -c 'UefiDecompress\|gEfiDecompressProtocolGuid' "$S/mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/MdeModulePkg/Core/Dxe/DxeMain/OUTPUT/DxeCore.map" 2>/dev/null
echo
echo "=== 5) the diagnostic symbols in the final FV modules ==="
NM=$(find "$S/mu" -name 'llvm-nm' -o -name 'nm' 2>/dev/null | head -1)
for efi in "$S/mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe/DEBUG/UniXNURamDiskDxe.efi" \
           "$S/mu/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/UniXNUPkg/Application/UniXNU/UniXNU/DEBUG/UniXNU.efi"; do
  [ -f "$efi" ] && echo "  $(basename "$efi"): $(stat -c%s "$efi") bytes"
done
echo
echo "=== 6) P0-1 originals unchanged ==="
sha256sum out/Mu-chenfeng-firstboot.img out/vendor_boot-chenfeng27-firstboot.img \
          out/firstboot/kernel.macho out/firstboot/ramdisk2.img 2>/dev/null
echo
echo "=== 7) host formatter test re-run ==="
bash "$O/host-test.sh" >/dev/null 2>&1 && echo "host test: PASS" || echo "host test: FAIL"
echo "FINALIZE_DONE"
