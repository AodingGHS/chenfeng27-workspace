#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault-resolve2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU/out/chenfeng/tree" || exit 1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.json" "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" <<'PY'
import json, pathlib, sys
sys.path.insert(0, 'kits/NativePrelink')
import native_prelink as np

PC  = 0xFFFFFFF004AB4B5C
FAR = 0xFFFFFFF005CFC9CC
plan = json.loads(pathlib.Path(sys.argv[1]).read_text())

def where(va, label):
    print('%s = %#x' % (label, va))
    hit = None
    for e in plan['extents']:
        if e['va'] <= va < e['va'] + e['size']:
            hit = e
            print('   module  : %s' % e['module'])
            print('   segment : %s' % e['segment'])
            print('   offset  : +%#x (extent %#x..%#x)' % (va - e['va'], e['va'], e['va'] + e['size']))
    if hit is None:
        print('   -> not inside any module extent (kernel-owned data?)')

where(PC, 'pc')
print()
where(FAR, 'far')
print()
print('=== nearest exported symbol <= pc ===')
data = pathlib.Path(sys.argv[2]).read_bytes()
meta = np.macho(data)
table = np.exports(data, meta)
near = sorted((va, names) for va, names in table.items() if va <= PC)[-5:]
for va, names in near:
    print('   %#x (+%#x)  %s' % (va, PC - va, ', '.join(sorted(names)[:2])))
PY
echo "FAULT_RESOLVE2_DONE"
