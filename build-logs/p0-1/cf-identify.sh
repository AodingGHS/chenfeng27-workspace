#!/usr/bin/env bash
# P0-1: identify the C:\cf "separately saved" files by content, not by name.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-1"
exec >"$O/cf-identify.log" 2>&1
TMP=$(mktemp -d /tmp/p0-1-cf.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
echo "identify time: $(date -Iseconds)"
echo
echo "=== C:\\cf\\uefi.img : boot.img structure ==="
python3 - <<'PY'
import gzip, struct
from pathlib import Path
p = Path('/mnt/c/cf/uefi.img')
d = p.read_bytes()
print('bytes:', len(d), 'magic:', d[:8])
ks, = struct.unpack_from('<I', d, 8)
print('kernel(gz) bytes:', ks)
try:
    plain = gzip.decompress(d[4096:4096+ks])
    print('decompressed shim+fv:', len(plain), 'shim magic:', plain[56:60])
    print('shim header(base,size):', struct.unpack_from('<QQ', plain, 8))
except Exception as e:
    print('decompress failed:', e)
PY
echo
echo "=== which workspace image has the same sha256 as C:\\cf\\uefi.img ? ==="
python3 - <<'PY'
import hashlib
from pathlib import Path
target = hashlib.sha256(Path('/mnt/c/cf/uefi.img').read_bytes()).hexdigest()
print('C:\\cf\\uefi.img sha256:', target)
for f in sorted(Path('/mnt/e/新建文件夹 (2)/out').glob('Mu-chenfeng*.img')):
    h = hashlib.sha256(f.read_bytes()).hexdigest()
    if h == target:
        print('  MATCH:', f)
PY
echo
echo "=== C:\\cf\\vb-firstboot.img : vendor_boot structure ==="
python3 - <<'PY'
import hashlib, struct
from pathlib import Path
p = Path('/mnt/c/cf/vb-firstboot.img')
d = p.read_bytes()
print('bytes:', len(d), 'magic:', d[:8])
ver, page = struct.unpack_from('<2I', d, 8)
addr, size = struct.unpack_from('<2I', d, 20)
dtb_size, = struct.unpack_from('<I', d, 2100)
rhead = d[4096:4096+16]
print(f'v{ver} page={page} ramdisk={size} addr={hex(addr)} dtb={dtb_size} ramdisk_head={rhead[:8]!r}')
print('ramdisk_kind:', 'UNXNFAT1' if rhead[:8]==b'UNXNFAT1' else ('FAT' if rhead[:2]==b'\xeb\x58' else 'other'))
PY
echo
echo "=== its FAT config (if raw FAT) ==="
python3 - <<'PY'
import struct
from pathlib import Path
p = Path('/mnt/c/cf/vb-firstboot.img')
d = p.read_bytes()
size, = struct.unpack_from('<I', d, 24)
ram = d[4096:4096+size]
(Path('/tmp/p0-1-vb.ramdisk')).write_bytes(ram)
print('ramdisk extracted to /tmp/p0-1-vb.ramdisk', len(ram))
PY
mdir -i /tmp/p0-1-vb.ramdisk :: 2>&1 | head -15
echo "--- root unixnu.toml"
mcopy -i /tmp/p0-1-vb.ramdisk ::/unixnu.toml "$TMP/vb.toml" 2>/dev/null && cat "$TMP/vb.toml"
echo "--- EFI/UniXNU/unixnu.toml"
mcopy -i /tmp/p0-1-vb.ramdisk ::/EFI/UniXNU/unixnu.toml "$TMP/vb2.toml" 2>/dev/null && cat "$TMP/vb2.toml"
rm -f /tmp/p0-1-vb.ramdisk
echo
echo "=== which workspace image has the same sha256 as C:\\cf\\vb-firstboot.img ? ==="
python3 - <<'PY'
import hashlib
from pathlib import Path
target = hashlib.sha256(Path('/mnt/c/cf/vb-firstboot.img').read_bytes()).hexdigest()
print('C:\\cf\\vb-firstboot.img sha256:', target)
for base in ('/mnt/e/新建文件夹 (2)/out', '/mnt/e/新建文件夹 (2)/build-logs'):
    for f in sorted(Path(base).rglob('*.img')):
        try:
            if f.stat().st_size != 100663296:
                continue
            if hashlib.sha256(f.read_bytes()).hexdigest() == target:
                print('  MATCH:', f)
        except OSError:
            continue
PY
echo "CF_IDENTIFY_DONE"
