#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-parse.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$W/build-logs/run/cpufull.adt" <<'PY'
import struct, sys, pathlib
data = pathlib.Path(sys.argv[1]).read_bytes()
print('size %d, magic %#x' % (len(data), struct.unpack_from('>I', data, 0)[0] if len(data) >= 4 else 0))
magic, totalsize, off_struct, off_strings, off_rsv, version, last_comp, boot_cpu, size_strings, size_struct = struct.unpack_from('>10I', data, 0)
print('totalsize %#x struct@%#x strings@%#x version %d boot_cpu %d' % (totalsize, off_struct, off_strings, version, boot_cpu))
strings = data[off_strings:off_strings + size_strings]

def name_at(off):
    end = data.index(b'\0', off_strings + off)
    return data[off_strings + off:end].decode()

# walk the structure block
at = off_struct
depth = 0
stack = []
cpu_shown = 0
while at < off_struct + size_struct:
    token = struct.unpack_from('>I', data, at)[0]
    if token == 1:  # FDT_BEGIN_NODE
        end = data.index(b'\0', at + 4)
        name = data[at + 4:end].decode()
        stack.append(name)
        path = '/' + '/'.join([s for s in stack if s])
        if path in ('/cpus', '/cpus/cpu0', '/cpus/cpu1') or path.startswith('/cpus/cpu'):
            if path in ('/cpus', '/cpus/cpu0', '/cpus/cpu7'):
                print('\n%s {' % path)
                cpu_shown += 1
        at = (end + 4 + 3) & ~3
    elif token == 2:  # FDT_END_NODE
        stack.pop()
        at += 4
    elif token == 3:  # FDT_PROP
        length, nameoff = struct.unpack_from('>II', data, at + 4)
        nm = name_at(nameoff)
        val = data[at + 12:at + 12 + length]
        path = '/' + '/'.join([s for s in stack if s])
        if path in ('/cpus', '/cpus/cpu0', '/cpus/cpu7'):
            if nm in ('max_cpus', 'reg', 'reg-private', 'device_type', 'compatible',
                      'cluster-type', 'l2-cache-id', 'l3-cache-id', 'l2-cache-size',
                      'l3-cache-size', 'l2-access-penalty', 'no-aic-ipi-required',
                      'cpu-id', 'state', 'timebase-frequency'):
                print('    %-22s len=%d  %s' % (nm, length, val.hex()))
        at = (at + 12 + length + 3) & ~3
    elif token == 4:  # FDT_NOP
        at += 4
    elif token == 9:  # FDT_END
        break
    else:
        print('unknown token %#x at %#x' % (token, at))
        break
PY
echo "ADT_PARSE_DONE"
