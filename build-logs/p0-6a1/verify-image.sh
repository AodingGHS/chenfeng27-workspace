#!/usr/bin/env bash
# P0-6A1: extract the modules from the new image, verify identity, and check the
# UTF-16LE page strings (the P0-6A "MISSING" report was an ASCII-vs-UTF16 artifact).
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a1"
S=/home/sx/chenfeng-local/p06a1.work
LOG="$O/verify-image.log"
exec >"$LOG" 2>&1
echo "verify at $(date -Iseconds)"
IMG="$W/out/Mu-chenfeng-p06a1-visibility.img"
ls -l "$IMG"
sha256sum "$IMG"
echo
echo "=== extract modules from the image ==="
mkdir -p "$O/extracted"
python3 - "$IMG" "$O/extracted" <<'PY'
import sys, gzip, struct, uuid, lzma, hashlib, pathlib
img, outdir = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
d = img.read_bytes(); ks = struct.unpack_from('<I', d, 8)[0]
plain = gzip.decompress(d[4096:4096+ks]); fd = plain[-0x300000:]
APP = uuid.UUID('9B665204-A133-47A2-9396-9E2B370A4E25').bytes_le
DRV = uuid.UUID('75CA63AD-FBAE-4A06-92A0-F937C671251D').bytes_le
LZ  = uuid.UUID('ee4e5898-3914-4259-9d6e-dc7bd79403cf').bytes_le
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
    for st, sec in iter_sections(fd[off:off+size][24:]):
        if st == 0x02 and sec[4:20] == LZ:
            data_off = struct.unpack_from('<H', sec, 20)[0]
            inner = lzma.decompress(sec[data_off:], format=lzma.FORMAT_ALONE)
            for g, nm in ((APP, 'UniXNU.efi'), (DRV, 'UniXNURamDiskDxe.efi')):
                i = inner.find(g)
                while i >= 0:
                    ft = inner[i+18]; fs = int.from_bytes(inner[i+20:i+23], 'little')
                    if ft in (7, 9) and 24 < fs < 0x400000:
                        pe = pe_from(inner[i+24:i+fs])
                        if pe and pe[:2] in (b'MZ', b'VZ'):
                            mods[nm] = pe; break
                    i = inner.find(g, i+1)
    off += (size+7) & ~7
for nm, pe in mods.items():
    (outdir / nm).write_bytes(pe)
    print(nm, len(pe), hashlib.sha256(pe).hexdigest())
PY
echo
echo "=== compare extracted vs build output ==="
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' | head -1)
DRV=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNURamDiskDxe.efi' | head -1)
sha256sum "$O/extracted/UniXNU.efi" "$APP" "$O/extracted/UniXNURamDiskDxe.efi" "$DRV"
echo
echo "=== UTF-16LE strings in the extracted real EFI (the P0-6A MISSING was an ASCII check) ==="
python3 - "$O/extracted/UniXNU.efi" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
for s in ('CONTINUE TO MENU IN', 'PRESS ANY KEY', 'CONTINUE IN', '(any key)'):
    u = s.encode('utf-16-le')
    offs = []
    i = 0
    while True:
        i = d.find(u, i)
        if i < 0: break
        offs.append(i); i += 1
    print(f'  {"found" if offs else "MISSING"}: {s!r} at {offs[:3]}')
# and the ASCII ones
for s in (b'CHENFENG P0-4 DIAG', b'FS DETAIL', b'BUILD '):
    print(f'  {"found" if s in d else "MISSING"}: {s.decode()}')
PY
echo
echo "=== build id 60602 (0x0000ECBA) and page telemetry strings ==="
python3 - "$O/extracted/UniXNU.efi" "$O/extracted/UniXNURamDiskDxe.efi" <<'PY'
import sys
for p in sys.argv[1:]:
    d = open(p, 'rb').read()
    print(p.split('/')[-1], 'ASCII 60602:', b'60602' in d, '| UTF16 60602:', '60602'.encode('utf-16-le') in d)
PY
echo
echo "=== preserved artefacts ==="
sha256sum "$W/out/Mu-chenfeng-p06a-visibility.img" "$W/out/Mu-chenfeng-p04-diag2.img" "$W/out/Mu-chenfeng-p04-diag3.img" "$W/out/Mu-chenfeng-p04-diag4.img" "$W/out/Mu-chenfeng-p04-diag5.img" 2>/dev/null
echo "VERIFY_DONE"
