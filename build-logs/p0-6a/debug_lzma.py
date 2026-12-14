#!/usr/bin/env python3
"""Debug the LZMA FV decompression."""
import gzip, struct, lzma, uuid
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
d = (W / 'out/Mu-chenfeng-p04-diag2.img').read_bytes()
ks = struct.unpack_from('<I', d, 8)[0]
plain = gzip.decompress(d[4096:4096+ks])
fd = plain[-0x300000:]
# outer FV -> file1
hdr = struct.unpack_from('<H', fd, 0x30)[0]
size0 = int.from_bytes(fd[0x48+20:0x48+23], 'little')
off1 = 0x48 + ((size0 + 7) & ~7)
size1 = int.from_bytes(fd[off1+20:off1+23], 'little')
fbytes = fd[off1:off1+size1]
s = fbytes[24:]
sz = int.from_bytes(s[0:3], 'little'); st = s[3]
sec = s[0:sz]
print('section type', hex(st), 'size', hex(sz))
guid = uuid.UUID(bytes_le=sec[4:20])
data_off = struct.unpack_from('<H', sec, 20)[0]
attrs = struct.unpack_from('<H', sec, 22)[0]
print('guid', guid, 'data_off', data_off, 'attrs', hex(attrs))
for base in (0, 4):
    payload = sec[base + data_off:]
    print(f'--- try base {base}: payload {len(payload)} head {payload[:20].hex()}')
    for fmt_name, fmt in (('alone', lzma.FORMAT_ALONE), ('auto', lzma.FORMAT_AUTO)):
        try:
            out = lzma.decompress(payload, format=fmt)
            print('   ', fmt_name, 'OK', len(out))
            Path('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/extracted/inner_fv.bin').write_bytes(out)
            raise SystemExit(0)
        except SystemExit:
            raise
        except Exception as e:
            print('   ', fmt_name, 'fail', repr(e)[:100])
