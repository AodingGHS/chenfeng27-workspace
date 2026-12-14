import struct, uuid, re
d = open('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/extracted/inner_fv.bin', 'rb').read()
FSG = uuid.UUID('8c8ce578-8a3d-4f1c-9935-896185c32dd3').bytes_le
print('FSG bytes', FSG.hex())
idx = [m.start() for m in re.finditer(re.escape(FSG), d)]
print('FSG offsets', [hex(i) for i in idx[:5]])
for i in idx[:3]:
    start = i - 0x10
    print('--- candidate FV start', hex(start))
    if start < 0:
        continue
    print('  zeroVec', d[start:start+16].hex())
    print('  fsguid ', uuid.UUID(bytes_le=d[start+0x10:start+0x20]))
    print('  fvlen  ', hex(struct.unpack_from('<Q', d, start+0x20)[0]))
    print('  sig    ', d[start+0x28:start+0x2c])
    print('  attrs  ', hex(struct.unpack_from('<I', d, start+0x2c)[0]))
    print('  hdrlen ', hex(struct.unpack_from('<H', d, start+0x30)[0]))
    print('  rev    ', d[start+0x35])
# also: what are the 8 bytes before the FV?
print('\nfirst 8 bytes:', d[:8].hex())
print('as section:', 'size', hex(int.from_bytes(d[0:3],'little')), 'type', hex(d[3]))
