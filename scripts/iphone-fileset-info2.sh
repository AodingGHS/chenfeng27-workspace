#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/iphone-fileset-info2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import struct, sys, tomllib
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/kits/XnuPrelink')
from native_prelink import unserialize_xml

MH_MAGIC_64 = 0xfeedfacf
MH_FILESET = 12
LC_SEGMENT_64 = 0x19
LC_FILESET_ENTRY = 0x80000023

def slices(data):
    magic, cpu, sub, ftype, ncmds, sizeofcmds, flags, _ = struct.unpack_from('<8I', data, 0)
    assert magic == MH_MAGIC_64 and ftype == MH_FILESET, f'{magic:#x} {ftype}'
    print(f'header: cpu={cpu:#x} sub={sub:#x} ncmds={ncmds} sizeofcmds={sizeofcmds}')
    out = []
    off = 32
    for index in range(ncmds):
        cmd, size = struct.unpack_from('<II', data, off)
        print(f'cmd {index}: {cmd:#x} size={size}')
        if cmd == LC_FILESET_ENTRY:
            vmaddr, fileoff = struct.unpack_from('<2Q', data, off + 8)
            entry_id_off, _res = struct.unpack_from('<2I', data, off + 24)
            ident = data[entry_id_off:data.index(b'\0', entry_id_off)].decode()
            out.append((ident, vmaddr, fileoff))
        off += size
    return out

def prelink_info_ids(data, entries):
    for ident, vmaddr, fileoff in entries:
        magic, cpu, sub, ftype, ncmds, sizeofcmds = struct.unpack_from('<6I', data, fileoff)
        if magic != MH_MAGIC_64:
            continue
        segments = []
        cmd_off = fileoff + 32
        for _ in range(ncmds):
            cmd, size = struct.unpack_from('<II', data, cmd_off)
            if cmd == LC_SEGMENT_64:
                name = data[cmd_off + 8:cmd_off + 24].split(b'\0', 1)[0].decode()
                vm, vs, foff, fsize = struct.unpack_from('<4Q', data, cmd_off + 24)
                segments.append((name, vm, vs, foff, fsize))
            cmd_off += size
        info = next((s for s in segments if s[0] == '__PRELINK_INFO'), None)
        if info is None:
            continue
        name, vm, vs, foff, fsize = info
        at = fileoff + foff
        metadata = unserialize_xml(data[at:at + fsize])
        ids = sorted(entry['CFBundleIdentifier'] for entry in metadata['_PrelinkInfoDictionary'])
        return ident, ids
    raise SystemExit('no slice with __PRELINK_INFO')

cache = Path('/mnt/e/新建文件夹 (2)/ios27/inputs/24A446/d93ap/kernelcache.decompressed')
data = cache.read_bytes()
entries = slices(data)
print('fileset entries:', [(n, hex(v), hex(f)) for n, v, f in entries])
ident, ids = prelink_info_ids(data, entries)
print('prelink info slice:', ident, 'kext ids:', len(ids))

ipad = tomllib.loads(Path('/home/sx/UniXNU-fork/profiles/os/ipados-27.0.1-24A446/profile.toml').read_text())
ipad_roots = list(ipad['kernel']['prelink'].get('roots', []))
have = set(ids)
candidates = [r for r in ipad_roots if r in have]
missing = [r for r in ipad_roots if r not in have]
print('ipad profile roots:', len(ipad_roots), 'present in iPhone cache:', len(candidates))
print('absent:', missing)
print()
print('roots = [')
for r in candidates:
    print(f'    "{r}",')
print(']')
PY
echo "IPHONE_FILESET_INFO2_DONE"
