#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ramdisk-load-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 - <<'PY'
import struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
for name in ('vendor_boot-chenfeng-handoff-check.img', 'vendor_boot-chenfeng-ipad-firstboot.img',
             'vendor_boot-chenfeng27-firstboot.img', '<device-serial>-before-cfum-vendor_boot_a.img'):
    p = W/'out'/name
    if not p.is_file():
        print(f'{name}: MISSING'); continue
    d = p.read_bytes()
    if len(d) < 4096:
        print(f'{name}: empty/too small ({len(d)})'); continue
    addr, size = struct.unpack_from('<2I', d, 20)
    dtb_size, = struct.unpack_from('<I', d, 2100)
    TABLE = 28 + 2048 + 4 + 16 + 8 + 8
    tsize, tcount, tentry, bcs = struct.unpack_from('<4I', d, TABLE)
    print(f'{name}: total={len(d)} ramdisk_size={size} ramdisk_addr={hex(addr)} '
          f'end={hex(addr+size)} dtb={dtb_size} table={tsize}/{tcount} bootconfig={bcs}')
    # bootconfig content
    PAGE=4096
    def align(v,a=PAGE): return -(-v//a)*a
    dtb_start = align(PAGE+size); table_start = align(dtb_start+dtb_size)
    bc_start = align(table_start+tsize)
    print(f'   bootconfig bytes: {d[bc_start:bc_start+bcs]!r}'[:400])
PY
echo
echo "=== TianoCompress availability ==="
find /home/sx/mu-silicium -name 'TianoCompress*' -not -path '*/.git/*' 2>/dev/null | head -5
find /home/sx -maxdepth 4 -name 'TianoCompress' -type f 2>/dev/null | head -5
echo "RAMDISK_LOAD_CHECK_DONE"
