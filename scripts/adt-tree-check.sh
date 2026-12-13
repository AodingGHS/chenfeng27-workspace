#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-tree-check.log"
RUN="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$RUN/kernel.macho.adt" <<'PY'
import struct, sys

data = open(sys.argv[1], 'rb').read()
print('ADT bytes:', len(data))

def node(off, depth=0, path=''):
    nprops, nchildren = struct.unpack_from('<II', data, off)
    off += 8
    props = {}
    for _ in range(nprops):
        name = data[off:off+32].split(b'\0')[0].decode('latin1')
        (length,) = struct.unpack_from('<I', data, off + 32)
        off += 36
        value = data[off:off+length]
        off += length + (-length % 4)
        props[name] = value
    name = props.pop('name', b'').split(b'\0')[0].decode('latin1')
    here = path + '/' + name if name else path
    return props, off, nchildren, here

def walk(off, depth=0, path=''):
    props, off, nchildren, here = node(off, depth, path)
    if depth <= 3 or 'ufs' in here:
        print('  ' * depth + here, '' if depth > 3 else '(%d props)' % len(props))
    if depth <= 3 and 'compatible' in props:
        print('  ' * depth + '  compatible:', props['compatible'].split(b'\0')[0].decode('latin1'))
    if 'ufs' in here or (depth == 3 and path.endswith('/arm-io')):
        for k in ('compatible', 'reg'):
            if k in props:
                v = props[k]
                if k == 'compatible':
                    print('  ' * depth + '  %s = %s' % (k, v.split(b'\0')[0].decode('latin1')))
                else:
                    print('  ' * depth + '  %s = %s (%d bytes)' % (k, v.hex(), len(v)))
    for _ in range(nchildren):
        off = walk(off, depth + 1, here)
    return off

end = walk(0)
print('consumed:', end, 'of', len(data))
PY
echo "ADT_TREE_CHECK_DONE"
