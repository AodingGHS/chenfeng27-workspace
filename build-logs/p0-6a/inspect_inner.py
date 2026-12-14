import re
d = open('/mnt/e/新建文件夹 (2)/build-logs/p0-6a/extracted/inner_fv.bin', 'rb').read()
print('len', len(d))
print('head64', d[:64].hex())
print('FVH offsets', [hex(m.start()) for m in re.finditer(b'_FVH', d)][:8])
print('PE offsets', [hex(m.start()) for m in re.finditer(b'PE\x00\x00', d)][:8])
