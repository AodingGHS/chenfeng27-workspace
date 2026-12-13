#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault-resolve.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU/out/chenfeng/tree" || exit 1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.json" "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" <<'PY'
import json, pathlib, sys
sys.path.insert(0, 'kits/NativePrelink')
import native_prelink as np

PC = 0xFFFFFFF004A0AB5C
plan = json.loads(pathlib.Path(sys.argv[1]).read_text())
print('=== extent containing pc ===')
for e in plan['extents']:
    if e['va'] <= PC < e['va'] + e['size']:
        print('  module   :', e['module'])
        print('  segment  :', e['segment'])
        print('  extent   : %#x .. %#x (offset %#x)' % (e['va'], e['va'] + e['size'], PC - e['va']))
print()
print('=== nearest symbols <= pc ===')
data = pathlib.Path(sys.argv[2]).read_bytes()
meta = np.macho(data)
table = np.exports(data, meta)
near = sorted((va, names) for va, names in table.items() if va <= PC)[-6:]
for va, names in near:
    print('  %#x (+%#x)  %s' % (va, PC - va, ', '.join(sorted(names)[:3])))
print()
print('=== nearest symbols around +8 (lr) ===')
for va, names in sorted((va, names) for va, names in table.items() if va <= 0xFFFFFFF004A0AB58)[-3:]:
    print('  %#x (+%#x)  %s' % (va, 0xFFFFFFF004A0AB58 - va, ', '.join(sorted(names)[:3])))
PY
echo "FAULT_RESOLVE_DONE"
