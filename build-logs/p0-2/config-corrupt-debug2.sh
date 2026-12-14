#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-2"
exec >"$O/config-corrupt-debug2.log" 2>&1
cd "$W"
T=$(mktemp -d /tmp/p0-2-cd2.XXXXXX)
trap 'rm -rf "$T"' EXIT
cp out/chenfeng-payload.img "$T/p.img"
python3 - "$T/p.img" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
d = bytearray(p.read_bytes())
occ = []
start = 0
while True:
    i = d.find(b'CHENFENG-TEST', start)
    if i < 0:
        break
    occ.append(i)
    start = i + 1
print('occurrences:', [hex(x) for x in occ])
i = occ[0]
d[i:i+6] = b'XXXXXX'
p.write_bytes(d)
print('after corrupt, bytes at', hex(i), ':', bytes(d[i:i+14]))
PY
echo "=== re-parse the corrupted payload ==="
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
print('raw[150:200]:', raw[150:200])
PY
echo "CONFIG_CORRUPT_DEBUG2_DONE"
