#!/usr/bin/env bash
# Compare module sets: stock recovery ramdisk vs our TWRP ramdisk.
set -u
STOCK="/mnt/e/新建文件夹 (2)/out/recovery_stock.img"
TMP=/tmp/stock-check
rm -rf "$TMP"; mkdir -p "$TMP"

python3 - "$STOCK" "$TMP/ramdisk.lz4" <<'PY'
import struct, sys
img, out = sys.argv[1], sys.argv[2]
d = open(img, 'rb').read()
ksize, rsize = struct.unpack_from('<II', d, 8)
hs = struct.unpack_from('<I', d, 20)[0]
page = 4096
ro = ((hs + page - 1)//page)*page + ((ksize + page - 1)//page)*page
open(out, 'wb').write(d[ro:ro+rsize])
print('stock ramdisk bytes', rsize)
PY

lz4 -d -f "$TMP/ramdisk.lz4" "$TMP/ramdisk.cpio" >/dev/null 2>&1 || { echo "lz4 fail"; exit 1; }
cd "$TMP" && rm -rf root && mkdir root && cd root && cpio -idm --quiet < ../ramdisk.cpio 2>/dev/null

OUT="/mnt/e/新建文件夹 (2)/build-logs/probe.txt"
{
  echo "time: $(date -Is)"
  echo "--- stock ramdisk top level ---"
  ls "$TMP/root" | head -20
  echo "--- stock modules count ---"
  ls "$TMP/root/vendor/lib/modules/" 2>/dev/null | wc -l
  echo "--- display/touch modules in stock ---"
  ls "$TMP/root/vendor/lib/modules/" 2>/dev/null | grep -iE 'drm|disp|panel|dsi|touch|synaptics|kgsl|adreno|ufs|i2c|spi' | head -20
  echo "--- stock init.recovery.qcom.rc insmod ---"
  grep -n 'insmod' "$TMP/root/init.recovery.qcom.rc" 2>/dev/null | head -20
  echo "--- stock recovery binary / twres? ---"
  ls "$TMP/root/system/bin/" 2>/dev/null | head -10
} > "$OUT" 2>&1
