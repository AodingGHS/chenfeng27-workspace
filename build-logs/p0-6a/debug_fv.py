#!/usr/bin/env python3
"""Debug the FV/FFS walk on one image."""
import gzip, struct, uuid, sys
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
d = (W / 'out/Mu-chenfeng-p04-diag2.img').read_bytes()
ks = struct.unpack_from('<I', d, 8)[0]
plain = gzip.decompress(d[4096:4096+ks])
fd = plain[-0x300000:]
print('fd len', len(fd))
i = 0
while True:
    j = fd.find(b'_FVH', i)
    if j < 0: break
    base = j - 0x28
    print('FV at', hex(base), ' sig_off', hex(j))
    if base >= 0:
        fv = fd[base:]
        fv_len = struct.unpack_from('<Q', fv, 0x20)[0]
        hdr_len = struct.unpack_from('<H', fv, 0x30)[0]
        attrs = struct.unpack_from('<I', fv, 0x2c)[0]
        rev = fv[0x37]
        print('  fv_len', hex(fv_len), 'hdr_len', hex(hdr_len), 'attrs', hex(attrs), 'rev', rev)
        fs_guid = uuid.UUID(bytes_le=fv[16:32])
        print('  fs guid', fs_guid)
        off = hdr_len
        n = 0
        while off + 24 <= fv_len and n < 8:
            name = fv[off:off+16]
            ftype = fv[off+18]
            size = int.from_bytes(fv[off+20:off+23], 'little')
            print('  file', n, 'guid', uuid.UUID(bytes_le=name), 'type', hex(ftype), 'size', hex(size), 'off', hex(off))
            if size == 0: break
            off += (size + 7) & ~7
            n += 1
    i = j + 4
