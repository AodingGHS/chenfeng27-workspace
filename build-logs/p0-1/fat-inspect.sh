#!/usr/bin/env bash
# P0-1: read-only inspection of the A and B raw FATs + look for persisted device-op logs.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-1"
exec >"$O/fat-inspect.log" 2>&1
TMP=$(mktemp -d /tmp/p0-1-fat.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
echo "inspect time: $(date -Iseconds)"
echo
echo "############ A FAT: out/firstboot/ramdisk.img (sha256 917f24d5...) ############"
ls -l "$W/out/firstboot/ramdisk.img"
echo "--- root listing"
mdir -i "$W/out/firstboot/ramdisk.img" :: 2>&1 | head -20
echo "--- unixnu.toml at root"
mcopy -i "$W/out/firstboot/ramdisk.img" ::/unixnu.toml "$TMP/a.toml" 2>&1 && { echo "[content]"; cat "$TMP/a.toml"; echo; }
echo
echo "############ B FAT: out/firstboot/ramdisk2.img (sha256 33c55224...) ############"
ls -l "$W/out/firstboot/ramdisk2.img"
echo "--- root listing"
mdir -i "$W/out/firstboot/ramdisk2.img" :: 2>&1 | head -20
echo "--- EFI/UniXNU listing"
mdir -i "$W/out/firstboot/ramdisk2.img" ::/EFI/UniXNU 2>&1 | head -20
echo "--- unixnu.toml under /EFI/UniXNU"
mcopy -i "$W/out/firstboot/ramdisk2.img" ::/EFI/UniXNU/unixnu.toml "$TMP/b.toml" 2>&1 && { echo "[content]"; cat "$TMP/b.toml"; echo; }
echo
echo "############ C packed ramdisk (UNXNFAT1): header only, no decompress ############"
python3 - <<'PY'
import struct
from pathlib import Path
p = Path('/mnt/e/新建文件夹 (2)/out/firstboot/ramdisk2-paked.ramdisk')
if not p.is_file():
    print('MISSING', p); raise SystemExit(0)
d = p.read_bytes()
magic, size, chunk, count = struct.unpack_from('<8sQII', d, 0)
print(f'bytes={len(d)} magic={magic!r} logical={size} chunk={chunk} count={count}')
print(f'logical expected 94286848: {size == 94286848}')
PY
echo
echo "############ persisted device-operation logs? ############"
grep -rln 'vendor_boot_a\|fastboot flash\|fastboot boot' "$W/build-logs" 2>/dev/null | grep -v 'p0-1/' | head -20
echo "--- any log with 07:12 / 07:21 / 07:24 timestamps?"
ls -la "$W/build-logs"/*.log 2>/dev/null | grep -E '07:(1[0-9]|2[0-9])' | head -20
echo "FAT_INSPECT_DONE"
