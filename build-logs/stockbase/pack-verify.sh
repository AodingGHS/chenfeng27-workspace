#!/usr/bin/env bash
# Stockbase rebuild: pack the first-screen payload onto the TRUE stock and verify the readback.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/stockbase"
LOG="$O/pack-verify.log"
mkdir -p "$O"
exec >"$LOG" 2>&1
cd "$W"
echo "run at $(date -Iseconds)  tz=$(date +%Z)"
echo

echo "=== 1) true stock + input digests ==="
sha256sum out/vendor_boot.img "/mnt/c/cf/restore/vendor_boot-stock.img" \
          out/firstboot/kernel.macho build-logs/firstboot/kernel.macho.adt \
          ios27/inputs/24A446/d93ap/StaticTrustCache out/firstboot/espsrc/EFI/UniXNU/unixnu.toml \
          out/firstboot/ramdisk2-paked.ramdisk | sed 's#/mnt/e/[^ ]*/#out/#'
python3 - <<'PY'
import struct
from pathlib import Path
hdr = Path('/mnt/e/新建文件夹 (2)/out/vendor_boot.img').read_bytes()
ver, page = struct.unpack_from('<2I', hdr, 8)
addr, size = struct.unpack_from('<2I', hdr, 20)
print(f'stock header: v{ver} page={page} ramdisk={size} ramdisk_addr={hex(addr)}')
assert addr == 0x1000000 and page == 4096 and ver == 4
PY

echo
echo "=== 2) pack the first-screen payload onto the true stock ==="
OUTIMG="$W/out/vendor_boot-chenfeng27-firstboot-stockbase.img"
python3 - "$W/out/vendor_boot.img" "$W/out/firstboot/ramdisk2-paked.ramdisk" "$OUTIMG" <<'PY'
import struct, sys
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import vendor_boot
stock, ramdisk, out = (Path(x) for x in sys.argv[1:4])
parts = vendor_boot.parse(stock.read_bytes())
print('stock parts: ramdisk=%d addr=%s dtb=%d table=%d bootconfig=%d' % (
    len(parts['ramdisk']), hex(parts['ramdisk_address']), len(parts['dtb']),
    len(parts['table']), len(parts['bootconfig'])))
image, report = vendor_boot.pack(parts, ramdisk.read_bytes())
out.write_bytes(image)
print('wrote', out.name, len(image), 'bytes')
print('new ramdisk: %d bytes @ %s' % (len(ramdisk.read_bytes()), hex(report['ramdisk_address'])))
PY
sha256sum "$OUTIMG"

echo
echo "=== 3) full readback verification ==="
python3 - "$OUTIMG" "$W/out/vendor_boot.img" "$W/out/firstboot/ramdisk2.img" <<'PY'
import hashlib, struct, subprocess, sys, tempfile
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import ramdisk, vendor_boot

image_path, stock_path, rawfat_path = (Path(x) for x in sys.argv[1:4])
image = image_path.read_bytes()
stock = vendor_boot.parse(stock_path.read_bytes())
PAGE = 4096
def align(v, a=PAGE): return -(-v // a) * a
ok = True
def check(name, cond, detail=''):
    global ok
    print(f'  [{"OK" if cond else "FAIL"}] {name} {detail}')
    ok = ok and bool(cond)

# header
ver, page = struct.unpack_from('<2I', image, 8)
addr, rsize = struct.unpack_from('<2I', image, 20)
dtb_size, = struct.unpack_from('<I', image, 2100)
table_off = 28 + 2048 + 4 + 16 + 8 + 8
tsize, tcount, tentry, bcs = struct.unpack_from('<4I', image, table_off)
check('header magic VNDRBOOT', image[:8] == b'VNDRBOOT')
check('header version/page', (ver, page) == (4, 4096), f'v{ver} page={page}')
check('ramdisk_addr == 0x1000000', addr == 0x1000000, hex(addr))
check('ramdisk size == packed input', rsize == 29060032, str(rsize))
check('image == partition (96 MiB)', len(image) == 100663296, str(len(image)))

# bounds
dtb_start = align(PAGE + rsize)
table_start = align(dtb_start + dtb_size)
bc_start = align(table_start + tsize)
total = bc_start + bcs
check('content end <= 96 MiB', total <= len(image), f'{total} (margin {len(image)-total})')

# stock DTB byte-identical + magic
dtb = image[dtb_start:dtb_start+dtb_size]
check('DTB magic d00dfeed', dtb[:4] == bytes.fromhex('d00dfeed'), dtb[:4].hex())
check('stock DTB byte-identical', dtb == stock['dtb'])

# AVB footer
footer = image[-64:]
orig, voff, vsize = struct.unpack_from('>3Q', footer, 12)
vbmeta_start = align(bc_start + bcs)
check('AVBf footer', footer[:4] == b'AVBf', footer[:4].decode('latin1'))
check('AVB vbmeta retargeted', voff == vbmeta_start, f'{voff}')

# decode the packed ramdisk and read the FAT back
packed = image[PAGE:PAGE+rsize]
with tempfile.TemporaryDirectory() as tmp:
    packed_p, fat_p = Path(tmp)/'packed', Path(tmp)/'ramdisk.img'
    packed_p.write_bytes(packed)
    ramdisk.decode(packed_p, fat_p, Path.home()/'mu-silicium/Mu_Basecore')
    decoded = fat_p.read_bytes()
    check('packed decodes to the round-B FAT',
          hashlib.sha256(decoded).hexdigest() == hashlib.sha256(rawfat_path.read_bytes()).hexdigest(),
          hashlib.sha256(decoded).hexdigest()[:16])
    listing = subprocess.run(['mdir', '-i', str(fat_p), '::/EFI/UniXNU'],
                             text=True, capture_output=True).stdout
    for name in ('kernel.macho', 'kernel.macho.adt', 'kernel.macho.trustcache', 'unixnu.toml'):
        check(f'FAT file readable: {name}', name.lower() in listing.lower())
    print('  FAT listing:')
    print('\n'.join('    ' + line for line in listing.splitlines() if line.strip()))
print('READBACK:', 'PASS' if ok else 'FAIL')
sys.exit(0 if ok else 1)
PY
echo
echo "=== 4) diff against the C round (what changed) ==="
python3 - "$W/out/vendor_boot-chenfeng27-firstboot.img" "$OUTIMG" <<'PY'
import struct, sys
from pathlib import Path
c, n = (Path(x).read_bytes() for x in sys.argv[1:3])
def hdr(d):
    ver, page = struct.unpack_from('<2I', d, 8)
    addr, size = struct.unpack_from('<2I', d, 20)
    return dict(ver=ver, page=page, addr=addr, size=size)
hc, hn = hdr(c), hdr(n)
print('C round     :', hc)
print('stockbase   :', hn)
print('changed vars:', {k: (hc[k], hn[k]) for k in hc if hc[k] != hn[k]})
PY
echo "STOCKBASE_PACK_VERIFY_DONE"
