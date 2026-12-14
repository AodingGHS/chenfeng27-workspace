#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/image-markers.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 - <<'PY'
import gzip, struct
from pathlib import Path
W = Path('/mnt/e/新建文件夹 (2)')
markers = [
    ('MR1 CHENFENG', 'MR1 diagnostic page'),
    ('MR2 CHENFENG', 'MR2 diagnostic page'),
    ('MR3 CHENFENG', 'MR3 diagnostic page'),
    ('DARWINBOOT: command line', 'DarwinBoot handoff print'),
    ('UniXNU', 'boot manager'),
    ('menu', 'menu'),
]
for name in ('Mu-chenfeng-ios27-cpu.img', 'Mu-chenfeng-handoff.img',
             'Mu-chenfeng-diag.img', 'Mu-chenfeng-memory-review3.img',
             'Mu-chenfeng-memory-review2.img', 'Mu-chenfeng.img'):
    p = W / 'out' / name
    if not p.is_file():
        print(f'{name}: MISSING'); continue
    d = p.read_bytes()
    ks, = struct.unpack_from('<I', d, 8)
    try:
        plain = gzip.decompress(d[4096:4096+ks])
    except Exception as e:
        print(f'{name}: decompress failed {e}'); continue
    found = [label for s, label in markers
             if s.encode('utf-16-le') in plain or s.encode() in plain]
    print(f'{name}: {found}')
PY
echo "IMAGE_MARKERS_DONE"
