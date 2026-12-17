#!/usr/bin/env bash
set -euo pipefail
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-generate.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
mkdir -p out/firstboot
python3 - <<'PY'
import os, sys, struct, json, tempfile
from pathlib import Path
sys.path.insert(0, 'ios27')
sys.path.insert(0, os.path.expanduser('~/UniXNU-fork/scripts'))
from unixnu import devicetree as dt
from unixnu.cli import parser
from unixnu.config import Context

DEVICE = '/mnt/e/新建文件夹 (2)/device-repos/UniXNU-chenfeng27'
OUT = Path('/mnt/e/新建文件夹 (2)/out/firstboot')
OUT.mkdir(parents=True, exist_ok=True)

with tempfile.TemporaryDirectory() as tmp:
    args = ['-D', DEVICE, '--out', tmp, '--os', 'ios-27.0.1-24A446']
    ctx = Context(parser().parse_args(['status', *args]))
    hw = dt.compile_hardware(ctx)
    adt = dt.generate(hw, ctx.board)
    (OUT / 'kernel.macho.adt').write_bytes(adt)
    (OUT / 'hardware.dtb').write_bytes(hw.read_bytes())
    print('wrote kernel.macho.adt:', len(adt), 'bytes')
    print('wrote hardware.dtb:', hw.stat().st_size, 'bytes')

# verify the ADT content (Apple-format ADT with chosen(); hardware nodes come from the FDT)
adt = (OUT / 'kernel.macho.adt').read_bytes()
tree = dt.read_fdt((OUT / "hardware.dtb").read_bytes())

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
dram_base = struct.unpack('<Q', c['dram-base'])[0]
dram_size = struct.unpack('<Q', c['dram-size'])[0]
print()
print('=== ADT chosen ===')
print('dram-base:', hex(dram_base), 'dram-size:', hex(dram_size), '=', dram_size, 'bytes')
print('random-seed:', len(c['random-seed']), 'bytes')
print('nvram-proxy-data:', 'nvram-proxy-data' in c)
print('darwinboot fields:', [k for k in c if k.startswith('darwinboot')])

print()
print('=== ADT hardware nodes (exports + memory + framebuffer + cpus) ===')
for node in tree.walk():
    name = node.name
    if 'unixnu,adt-name' in node.properties:
        print(f'  export {name}: adt-name={node.strings("unixnu,adt-name")[0]} enabled={node.enabled()}')
    if node.strings('device_type') == ['memory']:
        print(f'  memory {name}: reg={[dt.registers(node)]}')
    if name.startswith('framebuffer@'):
        print(f'  framebuffer {name}: reg={[dt.registers(node)]} width={node.scalar("width")} height={node.scalar("height")} stride={node.scalar("stride")}')
cpus = [n for n in tree.walk() if n.name.startswith('cpu@')]
print('  cpus:', len(cpus), 'enabled:', [n.name for n in cpus if n.enabled()])
inc = [n for n in tree.walk() if 'unixnu,adt-name' in n.properties and n.strings('unixnu,adt-name')[0] in ('intc','timer')]
print('  intc/timer:', [(n.name, n.enabled()) for n in inc])
PY
echo "ADT_GENERATE_DONE"
