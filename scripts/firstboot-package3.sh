#!/usr/bin/env bash
# Repack the first-screen vendor_boot with the PACKED (UNXNFAT1) ramdisk so it fits the
# bootloader's vendor-ramdisk region (the raw 90 MiB FAT exceeded the 0x2000000+64 MiB window).
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-package3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"

FAT="$W/out/firstboot/ramdisk2.img"          # /EFI/UniXNU layout, raw FAT
STOCK="$W/out/vendor_boot-chenfeng-handoff-check.img"
OUTIMG="$W/out/vendor_boot-chenfeng27-firstboot.img"
PACKED="$W/out/firstboot/ramdisk2-paked.ramdisk"

echo "=== input FAT ==="
ls -l "$FAT"

echo
echo "=== compress with UNXNFAT1 (TianoCompress) ==="
python3 - "$FAT" "$PACKED" "$HOME/mu-silicium/Mu_Basecore" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import ramdisk
fat, out, root = (Path(x) for x in sys.argv[1:4])
ramdisk.encode(fat, out, root)
data = out.read_bytes()
print('packed ramdisk:', len(data), 'bytes', '(%.2f MiB)' % (len(data)/1048576))
print('magic:', data[:8])
PY

echo
echo "=== pack the vendor_boot with the packed ramdisk ==="
python3 - "$STOCK" "$PACKED" "$OUTIMG" <<'PY'
import struct, sys
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import vendor_boot
stock, packed, out = (Path(x) for x in sys.argv[1:4])
parts = vendor_boot.parse(stock.read_bytes())
image, report = vendor_boot.pack(parts, packed.read_bytes())
out.write_bytes(image)
rs = struct.unpack_from('<I', image, 24)[0]
addr = struct.unpack_from('<I', image, 20)[0]
print(f'wrote {out} {len(image)} bytes')
print(f'ramdisk_size={rs} ({rs/1048576:.2f} MiB) addr={hex(addr)} end={hex(addr+rs)}')
print(f'end within 0x6000000: {addr+rs <= 0x6000000}')
PY

echo
echo "=== verify the packed geometry (header + first chunk) ==="
python3 - "$FAT" "$PACKED" <<'PY'
import struct, sys
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import ramdisk
fat, packed = (Path(x) for x in sys.argv[1:3])
data = packed.read_bytes()
magic, size, chunk, count = ramdisk.HEADER.unpack(data[:ramdisk.HEADER.size])
print('magic:', magic, 'logical size:', size, 'chunk:', chunk, 'count:', count)
print('expected logical:', fat.stat().st_size, 'match:', size == fat.stat().st_size)
print('chunk count expected:', (size + chunk - 1)//chunk, 'match:', count == (size + chunk-1)//chunk)
PY

echo
echo "=== sha256 ==="
sha256sum "$OUTIMG" "$PACKED"
echo "FIRSTBOOT_PACKAGE3_DONE"
