import sys, gzip, struct, uuid, lzma, hashlib, pathlib
img, outdir = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
d = img.read_bytes(); ks = struct.unpack_from('<I', d, 8)[0]
plain = gzip.decompress(d[4096:4096+ks]); fd = plain[-0x300000:]
APP = uuid.UUID('961578FE-B6B7-44c3-AF35-6BC705CD2B1F').bytes_le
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
            for g, nm in ((APP, 'Fat.efi'),):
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
