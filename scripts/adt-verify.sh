#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 - <<'PY'
import struct
from pathlib import Path

adt = Path('out/firstboot/kernel.macho.adt').read_bytes()
print('ADT bytes:', len(adt))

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

end = walk(0, '')
print('parsed end:', end, 'total:', len(adt), 'ok:', end == len(adt))
print()
print('=== node tree ===')
for path, vals in nodes:
    if 'device_type' in vals or 'unixnu,adt-name' in vals or 'width' in vals or path.endswith('/chosen'):
        dt_ = vals.get('device_type', b'').rstrip(b'\0').decode()
        adt_name = vals.get('unixnu,adt-name', b'').rstrip(b'\0').decode()
        extra = ''
        if 'reg' in vals:
            cells = struct.unpack_from(f'<{len(vals["reg"])//8}Q', vals['reg'])
            extra = f' reg={[hex(c) for c in cells]}'
        if 'width' in vals:
            extra += f' width={struct.unpack("<I", vals["width"])[0]} height={struct.unpack("<I", vals["height"])[0]} stride={struct.unpack("<I", vals["stride"])[0]}'
        print(f'  {path}: device_type={dt_} adt-name={adt_name}{extra}')

print()
print('=== chosen ===')
for path, vals in nodes:
    if path == '/device-tree/chosen':
        for k in ('dram-base','dram-size','random-seed','nvram-proxy-data'):
            if k in vals:
                v = vals[k]
                if k in ('dram-base','dram-size'):
                    print(f'  {k}: {hex(struct.unpack("<Q", v)[0])}')
                else:
                    print(f'  {k}: {len(v)} bytes')
        print('  darwinboot fields:', [k for k in vals if k.startswith('darwinboot')])

cpus = [p for p,_ in nodes if '/cpus/' in p and 'cpu@' in p]
print()
print('cpus:', len([p for p in cpus if p.count('/')==3]), '->', [p.split('/')[-1] for p in cpus if p.count('/')==3])
PY
echo "ADT_VERIFY_DONE"
