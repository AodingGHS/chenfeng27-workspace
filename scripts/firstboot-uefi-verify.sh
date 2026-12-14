#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-uefi-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== build log: required modules built ==="
for m in UniXNURamDiskDxe DarwinBoot UniXNU Gop GraphicsOutput; do
  c=$(grep -c -i "$m" "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null || echo 0)
  echo "  $m: $c references"
done
echo
echo "=== the DSC module list referenced by the build ==="
grep -iE 'UniXNURamDiskDxe|DarwinBoot.inf|UniXNU.inf|GraphicsOutput' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null | grep -iE '\.inf|Building' | head -8
echo
echo "=== the image structure ==="
python3 - <<'PY'
import gzip, struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
for name in ('Mu-chenfeng-firstboot.img', 'Mu-chenfeng-memory-review3.img', 'Mu-chenfeng-handoff.img'):
    p = W / 'out' / name
    if not p.is_file():
        continue
    d = p.read_bytes()
    print(f'=== {name} ({len(d)} bytes) ===')
    print('  magic:', d[:8])
    ks, = struct.unpack_from('<I', d, 8)
    plain = gzip.decompress(d[4096:4096+ks])
    print('  decompressed shim+firmware:', len(plain))
    # BootShim ARM64 header: check the magic at offset 56
    print('  shim ARM64 magic:', plain[56:60])
    print('  shim header (base, size):', struct.unpack_from('<QQ', plain, 8))
PY
echo
echo "=== the new image's DarwinBoot.efi strings (MZ + names) ==="
python3 - <<'PY'
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
efi = (W/'build-logs/chenfeng-firstboot/DarwinBoot.efi').read_bytes()
print('DarwinBoot.efi bytes:', len(efi), 'MZ:', efi[:2] == b'MZ')
for s in ('DARWINBOOT', 'DarwinBoot', 'kernel.macho', 'PlaceImage'):
    print(f'  {"found" if s.encode("utf-16-le") in efi else "MISSING"}: {s}')
PY
echo "FIRSTBOOT_UEFI_VERIFY_DONE"
