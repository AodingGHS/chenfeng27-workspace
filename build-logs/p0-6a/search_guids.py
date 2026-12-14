import uuid, re
d = open('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/extracted/inner_fv.bin', 'rb').read()
APP = uuid.UUID('9B665204-A133-47A2-9396-9E2B370A4E25').bytes_le
DRV = uuid.UUID('75CA63AD-FBAE-4A06-92A0-F937C671251D').bytes_le
for nm, g in (('APP', APP), ('DRV', DRV)):
    idx = [m.start() for m in re.finditer(re.escape(g), d)]
    print(nm, 'occurrences', [hex(i) for i in idx[:5]])
    for i in idx[:2]:
        print('  at', hex(i), 'type', hex(d[i+18]), 'size', hex(int.from_bytes(d[i+20:i+23], 'little')))
# also search the APP's ASCII title string
for s in (b'CHENFENG P0-4 DIAG', b'FS DETAIL'):
    idx = [m.start() for m in re.finditer(re.escape(s), d)]
    print(s.decode(), 'at', [hex(i) for i in idx[:5]])
