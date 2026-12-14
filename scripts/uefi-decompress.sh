#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-decompress.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 - <<'PY'
import gzip, io, struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')

def bootimg_info(path):
    data = path.read_bytes()
    print(f'=== {path.name} ({len(data)} bytes) ===')
    print('  magic:', data[:8])
    if data[:8] != b'ANDROID!':
        return
    kernel_size, = struct.unpack_from('<I', data, 8)
    print('  kernel(gz) size:', kernel_size)
    kernel = data[4096:4096+kernel_size]
    try:
        plain = gzip.decompress(kernel)
    except Exception as e:
        print('  gzip decompress failed:', e)
        return
    print('  decompressed:', len(plain), 'bootshim+firmware')
    for s in ('UniXNURamDiskDxe', 'UniXNULoader', 'UniXNUBootManager', 'GraphicsOutput',
              'GopFrameBuffer', 'EntryArg', 'DarwinBoot', 'gBS->HandleProtocol'):
        found = s.encode() in plain
        print(f'  {"found" if found else "MISSING"}: {s}')
    return plain

for name in ('Mu-chenfeng-memory-review3.img', 'Mu-chenfeng-memory-review2.img',
             'Mu-chenfeng-ios27-cpu.img', 'Mu-chenfeng-handoff.img'):
    p = W / 'out' / name
    if p.is_file():
        bootimg_info(p)
        print()

fd = (W / 'out/SILICIUM_UEFI.fd').read_bytes()
print('=== SILICIUM_UEFI.fd ===')
print('  bytes:', len(fd))
for s in ('UniXNURamDiskDxe', 'UniXNULoader', 'UniXNUBootManager', 'GraphicsOutput',
          'GopFrameBuffer', 'EntryArg', 'DarwinBoot'):
    print(f'  {"found" if s.encode() in fd else "MISSING"}: {s}')
# UTF-16 form too
for s in ('UniXNURamDiskDxe', 'GraphicsOutput', 'DarwinBoot'):
    u = s.encode('utf-16-le')
    print(f'  UTF-16 {"found" if u in fd else "MISSING"}: {s}')
PY
echo "UEFI_DECOMPRESS_DONE"
