#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-compile-cmd.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import json, pathlib, re
p = pathlib.Path('/home/sx/UniXNU/out/chenfeng/tree/build/native-ufs/compile-command.json')
print('exists:', p.exists())
if not p.exists():
    raise SystemExit(0)
d = json.loads(p.read_text())
cmd = d.get('command') or d.get('arguments') or ''
s = ' '.join(cmd) if isinstance(cmd, list) else str(cmd)
defines = sorted(set(re.findall(r'-D[A-Za-z_0-9]+', s)))
print('defines:')
for x in defines:
    print('  ', x)
print('has NATIVE_VERIFIED_BLOCK:', 'NATIVE_VERIFIED_BLOCK' in s)
print('has NATIVE_UFS_SOURCE_API:', 'NATIVE_UFS_SOURCE_API' in s)
PY
echo "UFS_COMPILE_CMD_DONE"
