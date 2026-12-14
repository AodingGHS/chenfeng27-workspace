#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/image-choice.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== chenfeng-ios27-cpu build: how was the image made? ==="
ls -la "$W/build-logs/chenfeng-ios27-cpu/" 2>/dev/null | head -8
grep -n -i 'stage\|diagnostic\|menu\|MR\|handoff\|UniXNU.efi\|cp .*img\|sha256' "$W/build-logs/chenfeng-ios27-cpu/uefi.log" 2>/dev/null | grep -vi 'compile\|clang\|-I/' | head -12
echo
echo "=== chenfeng-handoff build provenance ==="
ls -la "$W/build-logs/chenfeng-handoff/" 2>/dev/null | head -8
grep -n -i 'stage\|diagnostic\|menu\|MR\|handoff\|UniXNU.efi\|cp .*img' "$W/build-logs/chenfeng-handoff/uefi.log" 2>/dev/null | grep -vi 'compile\|clang\|-I/' | head -12
echo
echo "=== diagnostic / stop strings inside the boot images' firmware (decompressed) ==="
python3 - <<'PY'
import gzip, struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
markers = {
    'MR1 CHENFENG': 'mr1 diagnostic',
    'MR2 CHENFENG': 'mr2 diagnostic',
    'MR3 CHENFENG': 'mr3 diagnostic',
    'DARWINBOOT: command line': 'darwinboot handoff',
    'UniXNU': 'boot manager',
}
for name in ('Mu-chenfeng-ios27-cpu.img', 'Mu-chenfeng-handoff.img',
             'Mu-chenfeng-diag.img', 'Mu-chenfeng-memory-review3.img',
             'Mu-chenfeng-memory-review2.img', 'Mu-chenfeng.img'):
    p = W / 'out' / name
    if not p.is_file():
        continue
    d = p.read_bytes()
    ks, = struct.unpack_from('<I', d, 8)
    plain = gzip.decompress(d[4096:4096+ks])
    found = [label for s, label in markers.items()
             if s.encode('utf-16-le') in plain or s.encode() in plain]
    print(f'{name}: {found}')
PY
echo "IMAGE_CHOICE_DONE"
