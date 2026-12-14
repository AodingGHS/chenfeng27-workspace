#!/usr/bin/env bash
# P0-6A final verify: extract the modules from the new image and compare with the build.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a"
S=/home/sx/chenfeng-local/p06a.work
LOG="$O/verify-image.log"
exec >"$LOG" 2>&1
echo "verify at $(date -Iseconds)"
IMG="$W/out/Mu-chenfeng-p06a-visibility.img"
echo "=== image ==="
ls -l "$IMG"
sha256sum "$IMG"
echo
echo "=== extract modules from the image (same parser as the historical images) ==="
python3 - "$IMG" "$O/extracted/p06a" <<'PY'
import sys, gzip, struct, uuid, lzma, hashlib, pathlib
img = pathlib.Path(sys.argv[1]); outdir = pathlib.Path(sys.argv[2]); outdir.mkdir(parents=True, exist_ok=True)
d = img.read_bytes()
ks = struct.unpack_from('<I', d, 8)[0]
plain = gzip.decompress(d[4096:4096+ks]); fd = plain[-0x300000:]
APP = uuid.UUID('9B665204-A133-47A2-9396-9E2B370A4E25').bytes_le
DRV = uuid.UUID('75CA63AD-FBAE-4A06-92A0-F937C671251D').bytes_le
LZ = uuid.UUID('ee4e5898-3914-4259-9d6e-dc7bd79403cf').bytes_le
def iter_sections(data):
    off = 0
    while off + 4 <= len(data):
        size = int.from_bytes(data[off:off+3], 'little'); st = data[off+3]
        if size in (0, 0xFFFFFF) or off+size > len(data): break
        yield st, data[off:off+size]; off += (size+3) & ~3
def pe_from(data):
    for st, sec in iter_sections(data):
        if st in (0x10, 0x11): return sec[4:]
    return None
mods = {}
hdr = struct.unpack_from('<H', fd, 0x30)[0]
off = hdr
while off + 24 <= len(fd):
    name = fd[off:off+16]; size = int.from_bytes(fd[off+20:off+23], 'little')
    if name == b'\xff'*16 or size in (0, 0xFFFFFF) or off+size > len(fd): break
    fbytes = fd[off:off+size]
    for st, sec in iter_sections(fbytes[24:]):
        if st == 0x02 and sec[4:20] == LZ:
            data_off = struct.unpack_from('<H', sec, 20)[0]
            inner = lzma.decompress(sec[data_off:], format=lzma.FORMAT_ALONE)
            for g, nm in ((APP, 'UniXNU.efi'), (DRV, 'UniXNURamDiskDxe.efi')):
                i = inner.find(g)
                while i >= 0:
                    ftype = inner[i+18]; fsz = int.from_bytes(inner[i+20:i+23], 'little')
                    if ftype in (7, 9) and 24 < fsz < 0x400000:
                        pe = pe_from(inner[i+24:i+fsz])
                        if pe and pe[:2] in (b'MZ', b'VZ'):
                            mods[nm] = pe; break
                    i = inner.find(g, i+1)
    off += (size+7) & ~7
for nm, pe in mods.items():
    (outdir / nm).write_bytes(pe)
    print(nm, len(pe), hashlib.sha256(pe).hexdigest())
PY
echo
echo "=== compare with the build output ==="
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' | head -1)
DRV=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNURamDiskDxe.efi' | head -1)
sha256sum "$O/extracted/p06a/UniXNU.efi" "$APP" "$O/extracted/p06a/UniXNURamDiskDxe.efi" "$DRV"
echo
echo "=== build id 60601 (0x0000ECB9 LE) present in the driver ==="
python3 - "$O/extracted/p06a/UniXNURamDiskDxe.efi" "$O/extracted/p06a/UniXNU.efi" <<'PY'
import sys, struct
for p in sys.argv[1:]:
    d = open(p, 'rb').read()
    le = struct.pack('<I', 60601)
    print(p.split('/')[-1], '60601 LE bytes found:', d.count(le), '| 20261214 LE found:', d.count(struct.pack('<I', 20261214)))
PY
echo
echo "=== the page strings: forced-hold build ==="
python3 - "$O/extracted/p06a/UniXNU.efi" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
for s in (b'CHENFENG P0-4 DIAG', b'CONTINUE TO MENU IN', b'FS DETAIL'):
    print(('found  ' if s in d else 'MISSING'), s.decode())
PY
echo "VERIFY_DONE"
