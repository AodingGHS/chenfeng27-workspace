#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/iphone-prelink-info.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import sys, tomllib
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/kits/XnuPrelink')
from native_prelink import backed_offset, macho, unserialize_xml

cache = Path('/mnt/e/新建文件夹 (2)/ios27/inputs/24A446/d93ap/kernelcache.decompressed')
data = cache.read_bytes()
m = macho(data)
print('magic/cpu/subtype/kind:', hex(m['magic']), hex(m['cpu']), hex(m['subtype']), m['kind'])
parent = m['segments']
info = next(s for s in parent if s['name'] == '__PRELINK_INFO')
at = backed_offset(parent, info['va'], info['filesize'], len(data))
metadata = unserialize_xml(data[at:at + info['filesize']])
entries = metadata['_PrelinkInfoDictionary']
ids = sorted(entry['CFBundleIdentifier'] for entry in entries)
print('kext entries:', len(ids))

profile = Path('/mnt/e/新建文件夹 (2)/device-repos/UniXNU-chenfeng27/profiles/os/ios-27.0.1-24A446/profile.toml')
ipad = tomllib.loads(Path('/home/sx/UniXNU-fork/profiles/os/ipados-27.0.1-24A446/profile.toml').read_text())
ipad_roots = list(ipad['kernel']['prelink'].get('roots', []))
have = set(ids)
candidates = [r for r in ipad_roots if r in have]
missing = [r for r in ipad_roots if r not in have]
print('ipad profile roots:', len(ipad_roots))
print('present in the iPhone cache:', len(candidates))
print('absent from the iPhone cache:', missing)
print()
print('roots = [')
for r in candidates:
    print(f'    "{r}",')
print(']')
PY
echo "IPHONE_PRELINK_INFO_DONE"
