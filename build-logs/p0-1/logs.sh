#!/usr/bin/env bash
# P0-1: read the packaging records + identify every 96 MiB vendor_boot candidate by header.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-1"
exec >"$O/logs.log" 2>&1
echo "read time: $(date -Iseconds)"
echo
echo "############ A: build-logs/firstboot-package.log ############"
cat "$W/build-logs/firstboot-package.log" 2>/dev/null
echo
echo "############ A sha (firstboot-final.log) ############"
grep -n -i 'vendor_boot\|sha256' "$W/build-logs/firstboot-final.log" 2>/dev/null | head -10
echo
echo "############ B: build-logs/firstboot-package2.log ############"
cat "$W/build-logs/firstboot-package2.log" 2>/dev/null
echo
echo "############ C: build-logs/firstboot-package3.log ############"
cat "$W/build-logs/firstboot-package3.log" 2>/dev/null
echo
echo "############ Mu UEFI build record ############"
grep -n -i 'PROGRESS\|shim\|DarwinBoot\|sha256\|Mu-chenfeng' "$W/build-logs/chenfeng-firstboot/build.log" 2>/dev/null | tail -8
echo
echo "############ vendor_boot candidates: header + ramdisk head ############"
python3 - <<'PY'
import hashlib, struct
from pathlib import Path
cands = []
for base in ('/mnt/e/新建文件夹 (2)/out', '/mnt/c/cf'):
    p = Path(base)
    if not p.is_dir():
        continue
    for f in sorted(p.glob('*.img')):
        try:
            n = f.stat().st_size
        except OSError:
            continue
        if n == 100663296:
            cands.append(f)
print(f'{len(cands)} files of exactly 100,663,296 bytes:')
for f in cands:
    d = f.read_bytes()
    magic = d[:8]
    if magic != b'VNDRBOOT':
        print(f'  {f}: magic {magic!r} (not VNDRBOOT)')
        continue
    ver, page = struct.unpack_from('<2I', d, 8)
    addr, size = struct.unpack_from('<2I', d, 20)
    dtb_size, = struct.unpack_from('<I', d, 2100)
    rhead = d[4096:4096+16]
    kind = 'UNXNFAT1' if rhead[:8] == b'UNXNFAT1' else ('FAT' if rhead[:2] == b'\xeb\x58' else 'other')
    h = hashlib.sha256(d).hexdigest()[:16]
    print(f'  {f.name:42s} {h} v{ver} pg{page} ram={size:>10} {kind} dtb={dtb_size} addr={hex(addr)} end={hex(addr+size)}')
PY
echo "LOGS_DONE"
