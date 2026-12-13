#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-trace-eq.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''  if (PE_parse_boot_argn ("native-ufs-trace", &trace, sizeof (trace)) && trace && step >= trace) {'''
new = '''  if (PE_parse_boot_argn ("native-ufs-trace", &trace, sizeof (trace)) && trace && step == trace) {'''
assert old in t, 'trace helper'
p.write_text(t.replace(old, new, 1))
print('trace matches the exact step again')
PY
grep -n 'step == trace' "$F" | head -2
echo "UFS_TRACE_EQ_DONE"
