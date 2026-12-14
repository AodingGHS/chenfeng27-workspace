#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/mr3-image-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== AI-HANDOFF.md MR3 / memory-review mentions ==="
grep -n -i 'memory-review\|MR3\|mr3\|memory review\|诊断页' "$W/AI-HANDOFF.md" 2>/dev/null | head -20
echo
echo "=== build-logs/sm8635/mr3/README.md ==="
cat "$W/build-logs/sm8635/mr3/README.md" 2>/dev/null | head -40
echo
echo "=== files in build-logs/sm8635/mr3/ ==="
ls -la "$W/build-logs/sm8635/mr3/" 2>/dev/null | head -15
echo
echo "=== build-logs/chenfeng-ios27-cpu/uefi.log: which config/DTB used? ==="
grep -n 'memory-review\|MemoryReview\|MR3\|diagnostic\|boot_menu\|menu' "$W/build-logs/chenfeng-ios27-cpu/uefi.log" 2>/dev/null | head -10
echo
echo "=== the images' DTB sections (vendor_boot dtb vs boot.img) ==="
python3 - <<'PY'
import struct, gzip
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
for name in ('Mu-chenfeng-memory-review3.img', 'Mu-chenfeng-handoff.img', 'Mu-chenfeng-diag.img'):
    p = W / 'out' / name
    if not p.is_file():
        continue
    d = p.read_bytes()
    ks, = struct.unpack_from('<I', d, 8)
    print(f'{name}: total={len(d)} kernel_gz={ks} dtb={len(d)-4096-ks}')
PY
echo "MR3_IMAGE_CHECK_DONE"
