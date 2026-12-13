#!/usr/bin/env python3
"""Validate a chenfeng userdata root image against RootLayout.h / docs/guide/userdata.md.

Layout: 1 MiB header region, then the windows. The header's first block is the SHNGROOT manifest
whose SHA-256 over the first 4064 bytes is stored at 4064.
"""
import hashlib, pathlib, struct, sys

IMAGE = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/mnt/c/cf/userdata.img')
print('image:', IMAGE, f'{IMAGE.stat().st_size} bytes ({IMAGE.stat().st_size/2**30:.2f} GiB)')
HEADER = 1 << 20


def u32(b, o): return struct.unpack_from('<I', b, o)[0]
def u64(b, o): return struct.unpack_from('<Q', b, o)[0]


with IMAGE.open('rb') as f:
    m = f.read(4096)

fail = []
magic0, magic1 = u32(m, 0), u32(m, 4)
print(f'manifest magic: {magic0:08x} {magic1:08x}'
      f'{"  (SHNGROOT)" if (magic0, magic1) == (0x474e4853, 0x544f4f52) else "  NOT SHNGROOT"}')
if (magic0, magic1) != (0x474e4853, 0x544f4f52):
    print('FAIL: the header block is not a SHNGROOT manifest')
    sys.exit(1)

version, n, image_bytes = u32(m, 8), u32(m, 12), u64(m, 16)
print(f'version={version} entries={n} imageBytes={image_bytes} ({image_bytes/2**30:.3f} GiB)')
if not ((version == 1 and 0 < n <= 4) or (version == 2 and 0 < n <= 8)):
    fail.append('version/entry count')
if image_bytes > IMAGE.stat().st_size:
    fail.append('imageBytes exceeds the file')
if image_bytes < HEADER:
    fail.append('imageBytes smaller than the header region')

digest = hashlib.sha256(m[:4064]).digest()
print('manifest sha256:', 'match' if digest == m[4064:4096] else 'MISMATCH')
if digest != m[4064:4096]:
    fail.append('manifest digest')

windows, objects = 0, 0
for i in range(n):
    e = m[24 + 128 * i:24 + 128 * (i + 1)]
    name = e[0:32].decode('utf-8', 'ignore').split('\0')[0]
    off, size = u64(e, 32), u64(e, 40)
    flags = (u32(e, 48), u32(e, 52))
    kind = 'window' if flags == (512, 1) else 'object' if flags == (4096, 3) else f'unknown{flags}'
    windows += kind == 'window'
    objects += kind == 'object'
    print(f'  [{i}] {name:<16} {kind:<8} offset=0x{off:x} size={size} ({size/2**30:.3f} GiB)')
    if kind.startswith('unknown'):
        fail.append(f'entry {i} kind')
    if (off & 4095) or off < 4096 or off >= image_bytes:
        fail.append(f'entry {i} offset')
    if not size or size > image_bytes - off:
        fail.append(f'entry {i} size')
    if kind == 'window' and size % 512:
        fail.append(f'entry {i} window size not 512-aligned')
    if kind == 'window' and off < HEADER:
        fail.append(f'entry {i} window inside the header region')

print()
print(f'windows={windows} objects={objects}')
if windows < 2:
    fail.append('fewer than two windows (OS and SystemOS are both published)')

if fail:
    print('FAILURES:', '; '.join(fail))
    sys.exit(1)
print('image is consistent with RootLayout.h: OK')
