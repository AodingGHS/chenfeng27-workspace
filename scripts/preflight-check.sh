#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/preflight-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== 1) rollback image: out/vendor_boot-stock.img ==="
ls -l "$W/out/vendor_boot-stock.img" 2>/dev/null || echo "  MISSING: out/vendor_boot-stock.img"
echo
echo "=== all vendor_boot images in out/ (sizes + names) ==="
ls -l "$W/out"/*vendor_boot*.img "$W/out"/*stock*.img 2>/dev/null
echo
echo "=== cf/restore (stock backups) ==="
ls -l "$W/cf/restore/" 2>/dev/null | head -20
echo
echo "=== the handoff-check image: is it a stock rebuild? (ramdisk hash vs stock) ==="
python3 - <<'PY'
import struct, hashlib
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
for name in ('vendor_boot-chenfeng-handoff-check.img', 'vendor_boot-stock.img'):
    p = W / 'out' / name
    if not p.is_file():
        print(f'{name}: MISSING'); continue
    d = p.read_bytes()
    rs, = struct.unpack_from('<I', d, 24)
    print(f'{name}: {len(d)} bytes, ramdisk {rs}, sha256 {hashlib.sha256(d).hexdigest()[:16]}')
PY
echo
echo "=== slot history (last known) ==="
grep -rn 'current-slot' "$W/build-logs"/*.log "$W/build-logs"/*/*.log 2>/dev/null | tail -5
echo "PREFLIGHT_CHECK_DONE"
