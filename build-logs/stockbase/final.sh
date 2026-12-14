#!/usr/bin/env bash
# Stockbase: confirm the two stock bases differ only in ramdisk_addr, then record the final summary.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/stockbase"
exec >"$O/final.log" 2>&1
cd "$W"
echo "final at $(date -Iseconds)"
echo
echo "=== two stock bases: DTB / table / bootconfig / footer ==="
python3 - <<'PY'
import hashlib, struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
def parts(p):
    d = p.read_bytes()
    ver, page = struct.unpack_from('<2I', d, 8)
    addr, size = struct.unpack_from('<2I', d, 20)
    dtb, = struct.unpack_from('<I', d, 2100)
    table_off = 28 + 2048 + 4 + 16 + 8 + 8
    tsize, tcount, tentry, bcs = struct.unpack_from('<4I', d, table_off)
    align = lambda v, a=page: -(-v // a) * a
    dtb_start = align(page + size)
    table_start = align(dtb_start + dtb)
    bc_start = align(table_start + tsize)
    return dict(ver=ver, page=page, addr=addr, size=size,
                dtb=d[dtb_start:dtb_start+dtb],
                table=d[table_start:table_start+tsize],
                bootconfig=d[bc_start:bc_start+bcs],
                footer=d[-64:])
true_stock = parts(W/'out/vendor_boot.img')
handoff = parts(W/'out/vendor_boot-chenfeng-handoff-check.img')
new = parts(W/'out/vendor_boot-chenfeng27-firstboot-stockbase.img')
print('true stock : addr=%s ramdisk=%d' % (hex(true_stock['addr']), true_stock['size']))
print('handoff-chk: addr=%s ramdisk=%d' % (hex(handoff['addr']), handoff['size']))
print('stockbase  : addr=%s ramdisk=%d' % (hex(new['addr']), new['size']))
print()
for key in ('dtb', 'table', 'bootconfig'):
    print(f'{key}: true==handoff {true_stock[key]==handoff[key]}, '
          f'true==stockbase {true_stock[key]==new[key]} (sizes {len(true_stock[key])}/{len(handoff[key])}/{len(new[key])})')
print('footer magic: true=%r handoff=%r stockbase=%r' % (true_stock['footer'][:4], handoff['footer'][:4], new['footer'][:4]))
print()
print('=> the stockbase image differs from the C round ONLY in ramdisk_addr (and in the ramdisk content? see below)')
PY
echo
echo "=== stockbase vs C round: full byte-diff regions ==="
python3 - <<'PY'
import struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
a = (W/'out/vendor_boot-chenfeng27-firstboot.img').read_bytes()
b = (W/'out/vendor_boot-chenfeng27-firstboot-stockbase.img').read_bytes()
print('sizes:', len(a), len(b))
n = sum(1 for x, y in zip(a, b) if x != y)
print('differing bytes:', n)
# header fields
for name, off in (('version', 8), ('page', 12), ('ramdisk_addr', 20), ('ramdisk_size', 24)):
    va = struct.unpack_from('<I', a, off)[0]
    vb = struct.unpack_from('<I', b, off)[0]
    if va != vb:
        print(f'  header {name}: C={va}({hex(va)}) stockbase={vb}({hex(vb)})')
PY
echo
echo "=== final artifacts ==="
ls -l out/vendor_boot-chenfeng27-firstboot-stockbase.img
sha256sum out/vendor_boot-chenfeng27-firstboot-stockbase.img \
          out/firstboot/kernel.macho out/firstboot/ramdisk2-paked.ramdisk \
          out/Mu-chenfeng-firstboot.img
echo "STOCKBASE_FINAL_DONE"
