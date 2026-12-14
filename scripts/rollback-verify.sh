#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/rollback-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== C:\\cf\\restore\\vendor_boot-stock.img structure (via /mnt/c) ==="
python3 - <<'PY'
import struct, hashlib
from pathlib import Path
p = Path('/mnt/c/cf/restore/vendor_boot-stock.img')
if not p.is_file():
    print('MISSING', p); raise SystemExit(1)
d = p.read_bytes()
print('bytes:', len(d), '(96 MiB:', len(d) == 100663296, ')')
print('magic:', d[:8])
print('sha256:', hashlib.sha256(d).hexdigest())
rs, = struct.unpack_from('<I', d, 24)
print('ramdisk size:', rs)
print('header version/page:', struct.unpack_from('<2I', d, 8))
print('footer magic:', d[-64:-60])
dtb_size, = struct.unpack_from('<I', d, 2100)
print('dtb size:', dtb_size)
dtb_start = -(-(4096 + rs) // 4096) * 4096
print('dtb magic at', dtb_start, ':', d[dtb_start:dtb_start+4].hex())
PY
echo
echo "=== misc-fixed.img ==="
ls -l /mnt/c/cf/restore/misc-fixed.img 2>/dev/null
python3 -c "import hashlib;print(hashlib.sha256(open('/mnt/c/cf/restore/misc-fixed.img','rb').read()).hexdigest())" 2>/dev/null
echo
echo "=== the rollback script ==="
cat /mnt/c/cf/restore/restore-android.ps1 2>/dev/null | head -8
echo "ROLLBACK_VERIFY_DONE"
