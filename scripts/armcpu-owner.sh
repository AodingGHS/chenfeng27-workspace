#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-owner.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.json" <<'PY'
import json, pathlib, sys
plan = json.loads(pathlib.Path(sys.argv[1]).read_text())
STR = 0xfffffff004289e45
print('=== module that owns the panic string ===')
for e in plan['extents']:
    if e['va'] <= STR < e['va'] + e['size']:
        print(e['module'], e['segment'], hex(e['va']), hex(e['size']))
print()
print('=== modules containing "ARM" (any case) ===')
names = sorted({e['module'] for e in plan['extents']})
for n in names:
    if 'arm' in n.lower():
        print(' ', n)
print()
print('total modules:', len(names))
PY
echo "ARMCPU_OWNER_DONE"
