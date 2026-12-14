#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-verify2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 - <<'PY'
import struct
from pathlib import Path
adt = Path('out/firstboot/kernel.macho.adt').read_bytes()
nodes = []
def walk(pos, parent):
    props, children = struct.unpack_from('<II', adt, pos); pos += 8
    vals = {}
    for _ in range(props):
        raw, n = struct.unpack_from('<32sI', adt, pos); pos += 36
        name = raw.rstrip(b'\0').decode()
        vals[name] = adt[pos:pos+n]
        pos += (n+3)&~3
    name = vals.get('name', b'').rstrip(b'\0').decode()
    path = parent + '/' + name
    nodes.append((path, vals))
    for _ in range(children):
        pos = walk(pos, path)
    return pos
walk(0, '')
print('=== ALL ADT nodes (%d) ===' % len(nodes))
for path, vals in nodes:
    keys = {k: (len(v) if k not in ('name',) else v.rstrip(b'\0').decode()) for k, v in vals.items()}
    print(f'  {path}: {keys}')
PY
echo "ADT_VERIFY2_DONE"
