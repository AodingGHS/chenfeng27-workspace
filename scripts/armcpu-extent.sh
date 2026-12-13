#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-extent.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.json" <<'PY'
import json, pathlib, sys
plan = json.loads(pathlib.Path(sys.argv[1]).read_text())
mods = {}
for e in plan['extents']:
    mods.setdefault(e['module'], []).append((e['segment'], e['va'], e['size']))
for name in mods:
    if 'ARMCPU' in name.upper() or 'armcpu' in name:
        print(name)
        for seg, va, size in mods[name]:
            print('   %-16s va=%#x size=%#x' % (seg, va, size))
PY
echo "ARMCPU_EXTENT_DONE"
