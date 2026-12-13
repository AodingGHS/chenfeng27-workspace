#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/wrapper-cmd-debug.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/UniXNU/out/chenfeng/tree/scripts/build-native-ufs.sh')
t = p.read_text()
if 'DEBUG_CMD' in t:
    print('already instrumented')
else:
    old = "    result = subprocess.run(command, capture_output=True, text=True)"
    new = ("    if __import__('os').environ.get('NATIVE_UFS_DEBUG'):\n"
           "        print('DEBUG_CMD', ' '.join(command)[:1500], flush=True)\n"
           "    result = subprocess.run(command, capture_output=True, text=True)")
    assert old in t
    p.write_text(t.replace(old, new, 1))
    print('instrumented the tree wrapper')
PY
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$T" || exit 1
NATIVE_UFS_DEBUG=1 bash scripts/build-native-ufs.sh > /tmp/dbg.log 2>&1
echo "rc=$?"
grep -o 'DEBUG_CMD.*' /tmp/dbg.log | head -1 | cut -c1-1200
echo
echo "=== errors ==="
grep -n 'error' /tmp/dbg.log | head -5
echo "WRAPPER_CMD_DEBUG_DONE"
