#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-watchdog-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# the watchdog sits near the top, so the step variable must be declared there as well
t = t.replace('static volatile unsigned gLastStep = 0xffffffffU;\n', '', 1)
old = 'static bool gRootDiagnosticEnabled;'
new = 'static bool gRootDiagnosticEnabled;\nstatic volatile unsigned gLastStep = 0xffffffffU;   // last hostTrace step, for the watchdog'
assert old in t, 'diagnostic flag'
t = t.replace(old, new, 1)
p.write_text(t)
print('gLastStep moved above its first user')
PY
grep -n 'gLastStep' "$F" | head -5
echo "UFS_WATCHDOG_FIX_DONE"
