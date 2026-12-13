#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe19.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU/out/chenfeng/tree"
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" <<'PY'
import sys, pathlib
sys.path.insert(0, 'kits/NativePrelink')
import native_prelink as np
data = pathlib.Path(sys.argv[1]).read_bytes()
meta = np.macho(data)
print('magic', hex(meta['magic']) if 'magic' in meta else '', 'kind', meta.get('kind'))
for s in meta['segments']:
    print('seg', s['name'], hex(s['va']), hex(s['size']) if 'size' in s else '', hex(s.get('filesize', 0)))
PY
echo "CRUMB_PROBE19_DONE"
