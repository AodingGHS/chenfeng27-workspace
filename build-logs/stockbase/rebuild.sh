#!/usr/bin/env bash
# Stockbase rebuild: verify the true stock, repack the first-screen payload onto it, verify the readback.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/stockbase"
LOG="$O/rebuild.log"
mkdir -p "$O"
exec >"$LOG" 2>&1
cd "$W"
echo "run at $(date -Iseconds)  tz=$(date +%Z)"
echo
echo "=== 1) true stock verification ==="
python3 - <<'PY'
import hashlib, struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
stock = W/'out/vendor_boot.img'
restore = Path('/mnt/c/cf/restore/vendor_boot-stock.img')
a = stock.read_bytes()
b = restore.read_bytes()
ha, hb = hashlib.sha256(a).hexdigest(), hashlib.sha256(b).hexdigest()
print('out/vendor_boot.img        :', len(a), ha)
print('C:/cf/restore/vendor_boot-stock.img:', len(b), hb)
print('IDENTICAL:', a == b)
ver, page = struct.unpack_from('<2I', a, 8)
addr, size = struct.unpack_from('<2I', a, 20)
dtb, = struct.unpack_from('<I', a, 2100)
print(f'header: v{ver} page={page} ramdisk={size} ramdisk_addr={hex(addr)} dtb={dtb}')
assert addr == 0x1000000, 'stock ramdisk_addr is not 0x1000000'
print('stock ramdisk_addr == 0x1000000: OK')
PY

echo
echo "=== 2) inputs for the new image ==="
ls -l out/firstboot/kernel.macho build-logs/firstboot/kernel.macho.adt \
      ios27/inputs/24A446/d93ap/StaticTrustCache out/firstboot/espsrc/EFI/UniXNU/unixnu.toml \
      out/firstboot/ramdisk2-paked.ramdisk

echo
echo "=== 3) compare the two stocks' bootconfig / DTB / table ==="
python3 - <<'PY'
import struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
def parts(p):
    d = p.read_bytes(); page = struct.unpack_from('<I', d, 8)[1]
    size = struct.unpack_from('<I', d, 20)[1]; addr = struct.unpack_from('<I', d, 20)[0]
    dtb, = struct.unpack_from('<I', d, 2100)
    table_off = 28 + 2048 + 4 + 16 + 8 + 8
    tsize, tcount, tentry, bcs = struct.unpack_from('<4I', d, table_off)
    align = lambda v, a=page: -(-v // a) * a
    dtb_start = align(page + size)
    table_start = align(dtb_start + dtb)
    bc_start = align(table_start + tsize)
    return dict(dtb=d[dtb_start:dtb_start+dtb], table=d[table_start:table_start+tsize],
                bootconfig=d[bc_start:bc_start+bcs], footer=d[-64:])
import hashlib
s = parts(W/'out/vendor_boot.img')
h = parts(W/'out/vendor_boot-chenfeng-handoff-check.img')
for key in ('dtb', 'table', 'bootconfig'):
    print(f'{key}: stock {len(s[key])} B, handoff-check {len(h[key])} B, identical={s[key]==h[key]}')
if s['bootconfig'] != h['bootconfig']:
    print('  stock bootconfig:', s['bootconfig'])
    print('  handoff bootconfig:', h['bootconfig'])
PY
echo "STOCKBASE_STEP1_DONE"
