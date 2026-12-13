#!/usr/bin/env bash
# Sanity-check the built recovery ramdisk: it must contain TWRP itself, our
# device tree's recovery.fstab, and the chenfeng touch module.
set -u
IMG="/mnt/e/新建文件夹 (2)/out/twrp-chenfeng-12.1.img"
TMP=/tmp/twrp-check
rm -rf "$TMP"; mkdir -p "$TMP"

python3 - "$IMG" "$TMP/ramdisk.lz4" <<'PY'
import struct, sys
img, out = sys.argv[1], sys.argv[2]
d = open(img, 'rb').read()
ksize, rsize = struct.unpack_from('<II', d, 8)
hs = struct.unpack_from('<I', d, 20)[0]
page = 4096
ro = ((hs + page - 1)//page)*page + ((ksize + page - 1)//page)*page
open(out, 'wb').write(d[ro:ro+rsize])
print('ramdisk bytes', rsize)
PY

lz4 -d -f "$TMP/ramdisk.lz4" "$TMP/ramdisk.cpio" >/dev/null 2>&1 || { echo "lz4 decompress failed"; exit 1; }
cd "$TMP" && rm -rf root && mkdir root && cd root && cpio -idm --quiet < ../ramdisk.cpio 2>/dev/null

echo "--- top level ---"; ls "$TMP/root" | head -20
echo "--- TWRP markers ---"
for p in sbin/recovery system/bin/recovery twres twrp.flags system/etc/recovery.fstab \
         vendor/lib/modules/synaptics_tcm2.ko vendor/lib/modules/xiaomi_touch.ko \
         init.recovery.qcom.rc prop.default; do
  [ -e "$TMP/root/$p" ] && echo "OK   $p" || echo "MISS $p"
done
echo "--- recovery binary ---"; file "$TMP/root/system/bin/recovery" 2>/dev/null
echo "--- twres size ---"; du -sh "$TMP/root/twres" 2>/dev/null
