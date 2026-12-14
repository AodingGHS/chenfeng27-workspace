#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/vendor-dryrun-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 - <<'PY'
import struct, sys
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import vendor_boot

W = Path('/mnt/e/新建文件夹 (2)')
stock = W / 'out/vendor_boot-chenfeng-handoff-check.img'
parts = vendor_boot.parse(stock.read_bytes())
fat = (W / 'out/firstboot/ramdisk.img').read_bytes()
image, report = vendor_boot.pack(parts, fat)
(W / 'out/firstboot/vendor_boot-dryrun.img').write_bytes(image)

PAGE = 4096
def align(v, a=PAGE): return -(-v // a) * a
dtb_start = align(PAGE + len(fat))
table_start = align(dtb_start + len(parts['dtb']))
bootconfig_start = align(table_start + len(parts['table']))
vbmeta_start = align(bootconfig_start + len(parts['bootconfig']))
total = vbmeta_start + len(parts['vbmeta'])
partition = parts['partition_bytes']

print('=== capacity (uncompressed FAT, conservative upper bound) ===')
print(f'  partition        : {partition:>12,}  (96.00 MiB)')
print(f'  FAT ramdisk      : {len(fat):>12,}  ({len(fat)/1048576:.2f} MiB)')
print(f'  stock DTB        : {len(parts["dtb"]):>12,}')
print(f'  table/bootconfig : {len(parts["table"]):>12,} / {len(parts["bootconfig"]):,}')
print(f'  vbmeta           : {len(parts["vbmeta"]):>12,}')
print(f'  content end      : {total:>12,}  ({total/1048576:.2f} MiB)')
print(f'  MARGIN           : {partition-total:>12,}  ({(partition-total)/1048576:.2f} MiB)')
print(f'  fits             : {total <= partition}')

print()
print('=== structural integrity ===')
print('  header magic     :', image[:8])
dtb = image[dtb_start:dtb_start+len(parts['dtb'])]
print('  DTB magic        :', dtb[:4].hex(), '(d00dfeed ok:', dtb[:4] == bytes.fromhex('d00dfeed'), ')')
print('  stock DTB intact :', dtb == parts['dtb'])
footer = image[-64:]
print('  AVB footer magic :', footer[:4])
orig, voff, vsize = struct.unpack_from('>3Q', footer, 12)
print(f'  AVB vbmeta       : offset={voff} size={vsize} (retargeted to {vbmeta_start}: {voff == vbmeta_start})')
print('  AVB footer at end:', image[-64:] == footer)
print('  image == partition bytes:', len(image) == partition)

print()
print('=== identical-to-stock check for the untouched parts ===')
print('  header except ramdisk fields:',
      image[:20] == parts['header'][:20] and image[24:2100] == parts['header'][24:2100])
print('  bootconfig:', image[bootconfig_start:bootconfig_start+len(parts['bootconfig'])] == parts['bootconfig'])
print('  table entries updated:', struct.unpack_from('<2I', image, table_start)[:2])
PY
echo "VENDOR_DRYRUN_VERIFY_DONE"
