#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/wrapper-werror-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/scripts/build-native-ufs.sh')
t = p.read_text()
if "elif value == '-Werror':" in t:
    print('already fixed')
else:
    old = "        elif value in drop_defines:\n            pass"
    new = "        elif value == '-Werror':\n            pass\n        elif value in drop_defines:\n            pass"
    assert old in t, 'anchor'
    p.write_text(t.replace(old, new, 1))
    print('restored the -Werror strip')
PY
grep -n 'Werror' /home/sx/UniXNU/scripts/build-native-ufs.sh | head -3
echo "WRAPPER_WERROR_FIX_DONE"
