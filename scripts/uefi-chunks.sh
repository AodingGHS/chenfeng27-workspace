#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-chunks.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== bootimg.py uefi-chunks encoder ==="
sed -n '60,160p' "$F/scripts/unixnu/bootimg.py" 2>/dev/null
echo
echo "=== how the payload ramdisk (FAT) is built ==="
grep -rn 'mkfs.fat\|mtools\|fat\|ramdisk\|payload.img\|uefi-chunks' "$F/scripts/unixnu/payload.py" 2>/dev/null | head -20
echo
echo "=== parse the stock vendor_boot to measure overhead ==="
python3 - "$W/out/vendor_boot-chenfeng-handoff-check.img" <<'PY'
import struct, sys
data = open(sys.argv[1], 'rb').read()
PAGE = 4096
def align(v, a=PAGE): return -(-v // a) * a
print('image bytes:', len(data), '= %.2f MiB' % (len(data)/1048576))
print('magic:', data[:8])
ramdisk_size = struct.unpack_from('<I', data, 24)[0]
dtb_size = struct.unpack_from('<I', data, 2100)[0]
TABLE_OFFSET = 28 + 2048 + 4 + 16 + 8 + 8
table_size, table_count, table_entry, bootconfig_size = struct.unpack_from('<4I', data, TABLE_OFFSET)
dtb_start = align(PAGE + ramdisk_size)
table_start = align(dtb_start + dtb_size)
bootconfig_start = align(table_start + table_size)
vbmeta_start = align(bootconfig_start + bootconfig_size)
print('ramdisk:', ramdisk_size, ' dtb:', dtb_size, ' table:', table_size, ' bootconfig:', bootconfig_size)
print('vbmeta_start:', vbmeta_start)
print('footer:', data[-64:-60])
# vbmeta size from the footer
orig, voff, vsize = struct.unpack_from('>3Q', data, -64+12)
print('vbmeta_offset:', voff, ' vbmeta_size:', vsize, ' original_image_size:', orig)
print('overhead (image - ramdisk):', len(data) - ramdisk_size)
print('max ramdisk that fits:', len(data) - (len(data) - ramdisk_size))
PY
echo "UEFI_CHUNKS_DONE"
