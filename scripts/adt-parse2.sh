#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-parse2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$W/build-logs/run/cpufull.adt" <<'PY'
import struct, sys, pathlib
data = pathlib.Path(sys.argv[1]).read_bytes()

def parse(at, path=''):
    nprops, nchildren = struct.unpack_from('<II', data, at)
    at += 8
    props = {}
    for _ in range(nprops):
        key = data[at:at + 32].split(b'\0')[0].decode(errors='replace')
        ln = struct.unpack_from('<I', data, at + 32)[0]
        val = data[at + 36:at + 36 + ln]
        props[key] = val
        at += 36 + ln + (-ln % 4)
    nodes = []
    for _ in range(nchildren):
        nodes.append(at)
        sub, at = parse_child(at)
        nodes[-1] = sub
    return props, at

# nodes in this format do not carry their own name; the parent lists names as the
# first property "name".  Parse generically and print the cpu nodes.
def walk(at, depth=0, limit=[0]):
    nprops, nchildren = struct.unpack_from('<II', data, at)
    at += 8
    props = {}
    for _ in range(nprops):
        key = data[at:at + 32].split(b'\0')[0].decode(errors='replace')
        ln = struct.unpack_from('<I', data, at + 32)[0]
        props[key] = data[at + 36:at + 36 + ln]
        at += 36 + ln + (-ln % 4)
    name = props.get('name', b'?').split(b'\0')[0].decode(errors='replace')
    if name in ('cpus', 'cpu0', 'cpu7'):
        print('%s%s {' % ('  ' * depth, name))
        for key, val in props.items():
            if key in ('max_cpus', 'reg', 'reg-private', 'device_type', 'compatible',
                       'cluster-type', 'l2-cache-id', 'l3-cache-id', 'l2-cache-size',
                       'l3-cache-size', 'l2-access-penalty', 'no-aic-ipi-required',
                       'cpu-id', 'state', 'timebase-frequency'):
                print('%s  %-22s len=%d  %s' % ('  ' * depth, key, len(val), val.hex()))
    for _ in range(nchildren):
        at = walk(at, depth + 1)
    return at

walk(0)
PY
echo "ADT_PARSE2_DONE"
