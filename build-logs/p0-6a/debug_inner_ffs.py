#!/usr/bin/env python3
"""List the inner FV FFS files (from the extracted inner_fv.bin)."""
import struct, uuid
from pathlib import Path
p = Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/extracted/inner_fv.bin')
fv = p.read_bytes()
print('inner fv bytes', len(fv), 'sig', fv[0x28:0x2c])
print('fv_len', hex(struct.unpack_from('<Q', fv, 0x20)[0]), 'hdr_len', hex(struct.unpack_from('<H', fv, 0x30)[0]))
hdr = struct.unpack_from('<H', fv, 0x30)[0]
fv_len = min(struct.unpack_from('<Q', fv, 0x20)[0], len(fv))
off = hdr
n = 0
while off + 24 <= fv_len and n < 120:
    name = fv[off:off+16]
    if name == b'\xff'*16:
        print('free space at', hex(off)); break
    ftype = fv[off+18]
    size = int.from_bytes(fv[off+20:off+23], 'little')
    try:
        g = uuid.UUID(bytes_le=name)
    except Exception:
        g = '?'
    print(n, 'off', hex(off), 'guid', g, 'type', hex(ftype), 'size', hex(size))
    if size == 0: break
    off += (size + 7) & ~7
    n += 1
