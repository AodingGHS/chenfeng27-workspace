#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/debug-dram.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 -B - <<'PY'
import os, sys, struct
sys.path.insert(0, 'ios27')
sys.path.insert(0, os.path.expanduser('~/UniXNU-fork/scripts'))
from unixnu import devicetree as dt
from unixnu.cli import parser
from unixnu.config import Context
import tempfile

DEVICE = '/mnt/e/新建文件夹 (2)/device-repos/UniXNU-chenfeng27'
with tempfile.TemporaryDirectory() as tmp:
    args = ['-D', DEVICE, '--out', tmp, '--os', 'ios-27.0.1-24A446']
    ctx = Context(parser().parse_args(['status', *args]))
    blob = dt.compile_hardware(ctx).read_bytes()
    tree = dt.read_fdt(blob)
    mem = [n for n in tree.children if n.strings('device_type')==['memory'] and n.enabled()]
    print('memory nodes:', [n.name for n in mem])
    for n in mem:
        print('  reg:', [dt.registers(n)])
    adt = dt.generate(blob, ctx.board)
    # parse chosen
    def chosen(blob):
        pos = 0
        def walk(pos, parent):
            props, children = struct.unpack_from('<II', blob, pos); pos += 8
            vals = {}
            for _ in range(props):
                raw, n = struct.unpack_from('<32sI', blob, pos); pos += 36
                name = raw.rstrip(b'\0').decode()
                vals[name] = blob[pos:pos+n]; pos += (n+3)&~3
            path = parent + '/' + vals['name'].rstrip(b'\0').decode()
            if path == '/device-tree/chosen':
                return vals
            for _ in range(children):
                r = walk(pos, path)
                if r: return r
            return None
        return walk(0, '')
    c = chosen(adt)
    print('dram-base:', struct.unpack('<Q', c['dram-base'])[0], '= 0x%x' % struct.unpack('<Q', c['dram-base'])[0])
    print('dram-size:', struct.unpack('<Q', c['dram-size'])[0], '= 0x%x' % struct.unpack('<Q', c['dram-size'])[0])
    print('expected base 0x8c0000000:', struct.unpack('<Q', c['dram-base'])[0] == 0x8c0000000)
    print('expected size 0x20000000:', struct.unpack('<Q', c['dram-size'])[0] == 0x20000000)
PY
echo "DEBUG_DRAM_DONE"
