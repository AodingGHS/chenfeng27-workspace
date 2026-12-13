#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-volatile-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '  if (++gWaitCalls > 2000ULL) {'
new = '  if (__atomic_add_fetch (&gWaitCalls, 1ULL, __ATOMIC_RELAXED) > 2000ULL) {'
assert old in t, 'wait bound line'
p.write_text(t.replace(old, new, 1))
print('wait counter uses an atomic add (volatile increment is -Werror here)')
PY
grep -n 'gWaitCalls' "$F" | head -3
echo "UFS_VOLATILE_FIX_DONE"
