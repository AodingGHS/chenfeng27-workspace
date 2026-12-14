#!/usr/bin/env python3
"""Walk the FV-image file (type 0x0B) to find the inner FV; try LZMA + Tiano."""
import gzip, struct, uuid, lzma, subprocess, sys
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
d = (W / 'out/Mu-chenfeng-p04-diag2.img').read_bytes()
ks = struct.unpack_from('<I', d, 8)[0]
plain = gzip.decompress(d[4096:4096+ks])
fd = plain[-0x300000:]
fv = fd
hdr_len = struct.unpack_from('<H', fv, 0x30)[0]
# file 1 = FV image
off = 0x48
size0 = int.from_bytes(fv[off+20:off+23], 'little')
off1 = 0x48 + ((size0 + 7) & ~7)
size1 = int.from_bytes(fv[off1+20:off1+23], 'little')
data = fv[off1:off1+size1]
print('file1 guid', uuid.UUID(bytes_le=fv[off1:off1+16]), 'size', hex(size1))
s = data[24:]
o = 0
secs = []
while o + 4 <= len(s):
    sz = int.from_bytes(s[o:o+3], 'little'); st = s[o+3]
    print('section type', hex(st), 'size', hex(sz), 'at', hex(o))
    secs.append((st, s[o+4:o+sz]))
    if sz == 0 or sz == 0xFFFFFF: break
    o += (sz + 3) & ~3
for st, payload in secs:
    if st == 0x01:
        ulen = struct.unpack_from('<I', payload, 0)[0]
        cdata = payload[4:]
        print('compression section: uncompressed len', hex(ulen), 'compressed', len(cdata), 'head', cdata[:16].hex())
        for name, fn in (('lzma-alone', lambda c: lzma.decompress(c, format=lzma.FORMAT_ALONE)),
                         ('lzma-raw', lambda c: lzma.LZMADecompressor(format=lzma.FORMAT_ALONE).decompress(c)),
                         ('lzma-xz', lambda c: lzma.decompress(c))):
            try:
                out = fn(cdata)
                print('  ', name, 'OK', len(out), 'head', out[:32].hex())
                Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/extracted/inner_fv.bin').write_bytes(out)
                break
            except Exception as e:
                print('  ', name, 'fail', repr(e)[:80])
    if st == 0x02:
        g = uuid.UUID(bytes_le=payload[:16])
        print('GUID section', g, 'dataoff', struct.unpack_from('<H', payload, 16)[0])
