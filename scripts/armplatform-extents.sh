#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armplatform-extents.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.json" <<'PY'
import json, pathlib, sys
plan = json.loads(pathlib.Path(sys.argv[1]).read_text())
for e in plan['extents']:
    if e['module'] == 'com.apple.driver.AppleARMPlatform':
        print('%-16s va=%#x size=%#x' % (e['segment'], e['va'], e['size']))
PY
echo "ARMPLATFORM_EXTENTS_DONE"
