#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/iphone-fileset-info5.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import sys, tomllib
from pathlib import Path
sys.path.insert(0, '/home/sx/UniXNU-fork/kits/XnuPrelink')
from fileset_emit import prelink_info
from kc_image import Image

cache = Path('/mnt/e/新建文件夹 (2)/ios27/inputs/24A446/d93ap/kernelcache.decompressed')
image = Image(cache.read_bytes())
segment, metadata = prelink_info(image)
print('PRELINK_INFO segment: fileoff=%#x filesize=%d' % (segment['fileoff'], segment['filesize']))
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
echo "IPHONE_FILESET_INFO5_DONE"
