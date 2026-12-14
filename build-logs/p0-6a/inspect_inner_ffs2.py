import struct, uuid
d = open('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/extracted/inner_fv.bin', 'rb').read()
j = d.find(b'_FVH'); start = j - 0x28
fv = d[start:]
print('fv start', hex(start), 'len', len(fv))
fv_len = struct.unpack_from('<Q', fv, 0x20)[0]
hdr = struct.unpack_from('<H', fv, 0x30)[0]
print('fv_len', hex(fv_len), 'hdr', hex(hdr))
off = hdr; n = 0
while off + 24 <= min(fv_len, len(fv)) and n < 200:
    name = fv[off:off+16]
    if name == b'\xff'*16:
        print('free at', hex(off)); break
    ftype = fv[off+18]; size = int.from_bytes(fv[off+20:off+23], 'little')
    try: g = str(uuid.UUID(bytes_le=name))
    except Exception: g = '?'
    if n < 30 or size > 0x100000:
        print(n, hex(off), g, 'type', hex(ftype), 'size', hex(size))
    off += (size + 7) & ~7; n += 1
print('total entries walked', n)
