#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/vendor-measure.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 - <<'PY'
import struct
PAGE = 4096
def align(v, a=PAGE): return -(-v // a) * a
for name in ('vendor_boot-chenfeng-handoff-check.img', 'vendor_boot-chenfeng-ipad-adopt.img'):
    path = f'out/{name}'
    try:
        data = open(path, 'rb').read()
    except FileNotFoundError:
        continue
    print(f'=== {name} ===')
    print(' image bytes:', len(data), '= %.3f MiB (partition 96 MiB = 100663296)' % (len(data)/1048576))
    print(' magic:', data[:8])
    ramdisk_size = struct.unpack_from('<I', data, 24)[0]
    dtb_size = struct.unpack_from('<I', data, 2100)[0]
    TABLE_OFFSET = 28 + 2048 + 4 + 16 + 8 + 8
    table_size, table_count, table_entry, bootconfig_size = struct.unpack_from('<4I', data, TABLE_OFFSET)
    dtb_start = align(PAGE + ramdisk_size)
    table_start = align(dtb_start + dtb_size)
    bootconfig_start = align(table_start + table_size)
    vbmeta_start = align(bootconfig_start + bootconfig_size)
    orig, voff, vsize = struct.unpack_from('>3Q', data, len(data)-64+12)
    print(' ramdisk:', ramdisk_size, ' dtb:', dtb_size, ' table:', table_size, ' bootconfig:', bootconfig_size)
    print(' vbmeta_offset:', voff, ' vbmeta_size:', vsize)
    print(' footer magic:', data[-64:-60])
    # Space available for a ramdisk: partition - (header page + dtb + table + bootconfig + vbmeta + footer)
    overhead = PAGE + dtb_size + table_size + bootconfig_size + vsize
    fixed = PAGE + align(dtb_size) + align(table_size) + align(bootconfig_size) + align(vsize)
    print(' fixed overhead (page-aligned):', fixed, ' -> max ramdisk:', len(data) - fixed)
    print(' current ramdisk share: %.1f%% of partition' % (100.0*ramdisk_size/len(data)))
PY
echo "VENDOR_MEASURE_DONE"
