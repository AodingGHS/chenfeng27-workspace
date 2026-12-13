#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/iphone-fileset-info4.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import plistlib, struct, sys, tomllib
from pathlib import Path

MH_MAGIC_64 = 0xfeedfacf
MH_FILESET = 12
LC_SEGMENT_64 = 0x19
LC_FILESET_ENTRY = 0x80000035

def entries(data):
    magic, cpu, sub, ftype, ncmds, sizeofcmds = struct.unpack_from('<6I', data, 0)
    assert magic == MH_MAGIC_64 and ftype == MH_FILESET
    out = []
    offset = 32
    for _ in range(ncmds):
        cmd, length = struct.unpack_from('<II', data, offset)
        if cmd == LC_FILESET_ENTRY:
            va, fileoff, name_at = struct.unpack_from('<QQI', data, offset + 8)
            end = data.index(b'\0', offset + name_at)
            out.append((data[offset + name_at:end].decode(), va, fileoff))
        offset += length
    return out

def slice_segments(data, fileoff):
    magic, cpu, sub, ftype, ncmds, sizeofcmds = struct.unpack_from('<6I', data, fileoff)
    assert magic == MH_MAGIC_64
    segments = []
    offset = fileoff + 32
    for _ in range(ncmds):
        cmd, length = struct.unpack_from('<II', data, offset)
        if cmd == LC_SEGMENT_64:
            name = data[offset + 8:offset + 24].split(b'\0', 1)[0].decode()
            vm, vs, foff, fsize = struct.unpack_from('<4Q', data, offset + 24)
            segments.append((name, vm, vs, foff, fsize))
        offset += length
    return segments

cache = Path('/mnt/e/新建文件夹 (2)/ios27/inputs/24A446/d93ap/kernelcache.decompressed')
data = cache.read_bytes()
fileset = entries(data)
kernel = next((va, fileoff) for name, va, fileoff in fileset if name == 'com.apple.kernel')
segs = slice_segments(data, kernel[1])
info = next(s for s in segs if s[0] == '__PRELINK_INFO')
name, vm, vs, foff, fsize = info
at = kernel[1] + foff
raw = data[at:at + fsize].split(b'\0', 1)[0]
metadata = plistlib.loads(raw)
ids = sorted(entry['CFBundleIdentifier'] for entry in metadata['_PrelinkInfoDictionary'])
print('kext ids in the iPhone cache:', len(ids))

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
echo "IPHONE_FILESET_INFO4_DONE"
