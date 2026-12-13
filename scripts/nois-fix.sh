#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/nois-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
C="$HOME/chenfeng-local/drivers/NativeUfs/RootCommands.h"
python3 - "$F" "$C" <<'PY'
import pathlib, sys
f, c = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])

# remove the late declaration from the .cpp
t = f.read_text()
t = t.replace('static unsigned gNoIS = 0;       // native-ufs-nois: never read IS (0x20); completion comes from the OCS word\n', '')
f.write_text(t)
print('removed late gNoIS declaration from NativeUfs.cpp')

# declare it in the header, before the port that uses it
t = c.read_text()
if 'static unsigned gNoIS' in t:
    print('header already declares gNoIS')
else:
    old = 'struct HardwareTransferPort {'
    new = ('// native-ufs-nois: set from the boot args before any command runs; the port below must not read\n'
           '// IS (0x20) when it is set, because that read can stall on this controller.\n'
           'static unsigned gNoIS = 0;\n\nstruct HardwareTransferPort {')
    assert old in t, 'anchor'
    c.write_text(t.replace(old, new, 1))
    print('header now declares gNoIS')
PY
grep -n 'gNoIS' "$C" "$F" | head -4
echo "NOIS_FIX_DONE"
