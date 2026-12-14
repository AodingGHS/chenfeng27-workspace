#!/usr/bin/env bash
# Package the real kernel.macho into the first-screen vendor_boot and verify the readback.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-package.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

KERNEL="$W/out/firstboot/kernel.macho"
ADT="$W/build-logs/firstboot/kernel.macho.adt"
TRUST="$W/ios27/inputs/24A446/d93ap/StaticTrustCache"
MENU="$W/build-logs/firstboot/unixnu.toml"
STOCK="$W/out/vendor_boot-chenfeng-handoff-check.img"
FAT="$W/out/firstboot/ramdisk.img"
OUTIMG="$W/out/vendor_boot-chenfeng27-firstboot.img"

echo "=== inputs ==="
ls -l "$KERNEL" "$ADT" "$TRUST" "$MENU" "$STOCK"
echo
echo "=== trustcache identity (iPhone 24A446 / d93ap, not 17.7.11/iPad) ==="
echo "path: $TRUST"
sha256sum "$TRUST"
python3 - "$TRUST" <<'PY'
import sys
data = open(sys.argv[1], 'rb').read()
print('bytes:', len(data))
print('first 16 bytes:', data[:16].hex())
PY

echo
echo "=== build the FAT payload ==="
rm -f "$FAT"
TOTAL=$(( $(stat -c%s "$KERNEL") + $(stat -c%s "$ADT") + $(stat -c%s "$TRUST") + $(stat -c%s "$MENU") ))
SIZE=$(( (TOTAL + 400000 + 511) / 512 * 512 ))
echo "files total: $TOTAL -> FAT size: $SIZE"
truncate -s "$SIZE" "$FAT"
mkfs.fat -F 32 -s 8 -n UNIXNU "$FAT" >/dev/null 2>&1
mcopy -i "$FAT" "$KERNEL" ::kernel.macho
mcopy -i "$FAT" "$ADT"    ::kernel.macho.adt
mcopy -i "$FAT" "$TRUST"  ::kernel.macho.trustcache
mcopy -i "$FAT" "$MENU"   ::unixnu.toml
ls -l "$FAT"

echo
echo "=== pack the vendor_boot ==="
python3 - "$STOCK" "$FAT" "$OUTIMG" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import vendor_boot
stock, fat, out = (Path(x) for x in sys.argv[1:4])
parts = vendor_boot.parse(stock.read_bytes())
image, report = vendor_boot.pack(parts, fat.read_bytes())
out.write_bytes(image)
print('wrote', out, len(image), 'bytes')
print('ramdisk_address:', hex(report['ramdisk_address']))
PY

echo
echo "=== readback verification ==="
python3 - "$OUTIMG" "$STOCK" <<'PY'
import struct, sys, subprocess, tempfile
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import vendor_boot
image_path, stock_path = Path(sys.argv[1]), Path(sys.argv[2])
data = image_path.read_bytes()
stock = vendor_boot.parse(stock_path.read_bytes())
PAGE = 4096
def align(v, a=PAGE): return -(-v // a) * a
ramdisk_size = struct.unpack_from('<I', data, 24)[0]
dtb_size = struct.unpack_from('<I', data, 2100)[0]
dtb_start = align(PAGE + ramdisk_size)
table_start = align(dtb_start + dtb_size)
bootconfig_start = align(table_start + len(stock['table']))
vbmeta_start = align(bootconfig_start + len(stock['bootconfig']))
total = vbmeta_start + len(stock['vbmeta'])
ok = True
def check(name, cond, detail=''):
    global ok
    print(f'  [{"OK" if cond else "FAIL"}] {name} {detail}')
    ok = ok and cond
check('header magic VNDRBOOT', data[:8] == b'VNDRBOOT')
check('image == partition 96 MiB', len(data) == 100663296, f'{len(data)}')
check('content end <= 96 MiB', total <= 100663296, f'{total} (margin {100663296-total})')
dtb = data[dtb_start:dtb_start+dtb_size]
check('stock DTB d00dfeed', dtb[:4] == bytes.fromhex('d00dfeed'))
check('stock DTB intact', dtb == stock['dtb'])
check('AVBf footer', data[-64:-60] == b'AVBf')
orig, voff, vsize = struct.unpack_from('>3Q', data, len(data)-64+12)
check('AVB vbmeta retargeted', voff == vbmeta_start, f'{voff}')
# FAT contents
ramdisk = data[PAGE:PAGE+ramdisk_size]
with tempfile.TemporaryDirectory() as tmp:
    (Path(tmp)/'r.img').write_bytes(ramdisk)
    listing = subprocess.run(['mdir', '-i', str(Path(tmp)/'r.img'), '::'], text=True,
                             capture_output=True).stdout
    for name in ('kernel.macho', 'kernel.macho.adt', 'kernel.macho.trustcache', 'unixnu.toml'):
        check(f'FAT file {name}', name in listing)
    print('  FAT listing:')
    print('\n'.join('    ' + line for line in listing.splitlines() if line.strip()))
print('READBACK', 'PASS' if ok else 'FAIL')
sys.exit(0 if ok else 1)
PY
echo "FIRSTBOOT_PACKAGE_DONE"
