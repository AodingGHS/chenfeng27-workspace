#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/vendor-dryrun.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
rm -rf out/firstboot/fat && mkdir -p out/firstboot/fat
python3 - <<'PY'
from pathlib import Path
import shutil
W = Path('/mnt/e/新建文件夹 (2)')
out = W / 'out/firstboot'
# 1) realistic 93,634,560-byte placeholder kernel: stock kernelcache (74 MB) + zero pad.
cache = W / 'ios27/inputs/24A446/d93ap/kernelcache.decompressed'
body = cache.read_bytes()[:93634560]
if len(body) < 93634560:
    body = body + bytes(93634560 - len(body))
(out / 'kernel.macho').write_bytes(body)
# 2) the real ADT + trustcache produced/available locally.
shutil.copyfile(out / 'kernel.macho.adt', out / 'fat/kernel.macho.adt')
shutil.copyfile(W / 'ios27/inputs/24A446/d93ap/StaticTrustCache', out / 'fat/kernel.macho.trustcache')
(out / 'fat/kernel.macho').write_bytes(body)
print('placeholder kernel:', (out/'fat/kernel.macho').stat().st_size)
print('ADT:', (out/'fat/kernel.macho.adt').stat().st_size)
print('trustcache:', (out/'fat/kernel.macho.trustcache').stat().st_size)
PY

echo
echo "=== build the FAT image (mkfs.fat + mcopy) ==="
FAT=out/firstboot/ramdisk.img
SIZE=$(( (93736865 + 400000 + 511) / 512 * 512 ))
echo "FAT size: $SIZE bytes"
truncate -s "$SIZE" "$FAT"
mkfs.fat -F 32 -s 8 -n UNIXNU "$FAT" >/dev/null 2>&1 || mkfs.fat -F 16 -n UNIXNU "$FAT" >/dev/null 2>&1
mcopy -i "$FAT" out/firstboot/fat/kernel.macho ::kernel.macho
mcopy -i "$FAT" out/firstboot/fat/kernel.macho.adt ::kernel.macho.adt
mcopy -i "$FAT" out/firstboot/fat/kernel.macho.trustcache ::kernel.macho.trustcache
ls -l "$FAT"

echo
echo "=== pack the vendor_boot with the uncompressed FAT ramdisk (conservative) ==="
python3 - <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/scripts')
from unixnu import vendor_boot
W = Path('/mnt/e/新建文件夹 (2)')
stock = W / 'out/vendor_boot-chenfeng-handoff-check.img'
parts = vendor_boot.parse(stock.read_bytes())
fat = (W / 'out/firstboot/ramdisk.img').read_bytes()
print('stock partition:', parts['partition_bytes'], 'ramdisk:', len(fat), 'dtb:', len(parts['dtb']))
try:
    image = vendor_boot.pack(parts, fat)
except Exception as e:
    print('PACK FAILED:', e)
    raise SystemExit(1)
print('packed image bytes:', len(image), '= %.3f MiB' % (len(image)/1048576))
print('limit (96 MiB):', 100663296)
print('margin:', 100663296 - len(image), 'bytes (%.2f MiB)' % ((100663296-len(image))/1048576))
print('fits:', len(image) <= 100663296)
PY
echo "VENDOR_DRYRUN_DONE"
