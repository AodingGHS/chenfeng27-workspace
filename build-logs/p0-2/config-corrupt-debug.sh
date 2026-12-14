#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/config-corrupt-debug.log" 2>&1
cd "$W"
T=$(mktemp -d /tmp/p0-2-cdbg.XXXXXX)
trap 'rm -rf "$T"' EXIT
cp out/chenfeng-payload.img "$T/p.img"
python3 - "$T/p.img" <<'PY'
import sys
d = bytearray(open(sys.argv[1], 'rb').read())
i = d.find(b'CHENFENG-TEST')
print('find offset:', i, 'occurrences:', d.count(b'CHENFENG-TEST'))
d[i:i+6] = b'XXXXXX'
open(sys.argv[1], 'wb').write(d)
PY
echo "=== parse the corrupted payload via the verifier FAT reader ==="
python3 - "$T/p.img" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, 'build-logs/p0-2')
from verify import Fat, parse_toml, CONFIG_PATH
vol = Path(sys.argv[1]).read_bytes()
fat = Fat(vol)
raw = fat.lookup(CONFIG_PATH)
cfg = parse_toml(raw.decode('utf-8', 'replace'))
print('title:', cfg.get('ui', {}).get('title'))
print('config file bytes:', len(raw))
print('first 120 chars:', raw[:120])
PY
echo
echo "=== where is the config file's data cluster vs the found offset? ==="
python3 - "$T/p.img" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, 'build-logs/p0-2')
from verify import Fat, u16, u32
vol = Path('out/chenfeng-payload.img').read_bytes()
fat = Fat(vol)
# locate the file entry: walk root -> EFI -> UniXNU -> unixnu.toml
def find_entry(dir_bytes, want):
    lfn = []
    for off in range(0, len(dir_bytes) - 31, 32):
        e = dir_bytes[off:off+32]
        if e[0] == 0x00: break
        if e[0] == 0xE5: lfn = []; continue
        attr = e[11]
        if attr == 0x0F:
            chunk = (e[1:11]+e[14:26]+e[28:32]).decode('utf-16-le','ignore').split('\0')[0]
            lfn.insert(0, chunk); continue
        short = e[0:8].decode('ascii','ignore').rstrip()
        name = ''.join(lfn) or short
        lfn = []
        if name.lower() == want.lower() or short.lower() == want.lower():
            return e
    return None
root = vol[fat.root_off:fat.root_off + fat.root_dir_sectors*fat.bps]
e_efi = find_entry(root, 'EFI')
c_efi = u16(e_efi, 26)
dir_efi = b''.join(fat.cluster_data(c) for c in fat.chain(c_efi))
e_unix = find_entry(dir_efi, 'UniXNU')
c_unix = u16(e_unix, 26)
dir_unix = b''.join(fat.cluster_data(c) for c in fat.chain(c_unix))
e_toml = find_entry(dir_unix, 'unixnu.toml') or find_entry(dir_unix, 'UNIXNU~1')
c_toml = u16(e_toml, 26)
size = u32(e_toml, 28)
data_off = fat.data_off + (c_toml - 2) * fat.cluster_bytes
print('toml cluster:', c_toml, 'size:', size)
print('toml data offset in image:', data_off)
print('first 451 bytes hexdump head:', vol[data_off:data_off+60])
print('find offset of CHENFENG-TEST:', vol.find(b'CHENFENG-TEST'))
print('inside the toml data range:', data_off <= vol.find(b'CHENFENG-TEST') < data_off+size)
PY
echo "CONFIG_CORRUPT_DEBUG_DONE"
