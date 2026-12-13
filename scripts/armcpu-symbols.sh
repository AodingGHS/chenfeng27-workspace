#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-symbols.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
cd "$HOME/UniXNU/out/chenfeng/tree" || exit 1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" <<'PY'
import pathlib, sys
sys.path.insert(0, 'kits/NativePrelink')
import native_prelink as np
data = pathlib.Path(sys.argv[1]).read_bytes()
meta = np.macho(data)
table = np.exports(data, meta)
hits = []
for va, names in table.items():
    for n in names:
        if 'AppleARMCPU' in n:
            hits.append((va, n))
print('AppleARMCPU exports: %d' % len(hits))
for va, n in sorted(hits)[:60]:
    print('  %#x  %s' % (va, n))
PY
echo "ARMCPU_SYMBOLS_DONE"
