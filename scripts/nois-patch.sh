#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/nois-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
C="$HOME/chenfeng-local/drivers/NativeUfs/RootCommands.h"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-nois"
cp -f "$C" "$W/build-logs/RootCommands.h.before-nois"

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'gNoIS' in t:
    print('already patched')
    raise SystemExit(0)
old = 'static unsigned gUfsFix = 0;      // native-ufs-fix: apply every bring-up fix that needs a boot arg'
new = old + '\nstatic unsigned gNoIS = 0;       // native-ufs-nois: never read IS (0x20); completion comes from the OCS word'
assert old in t
t = t.replace(old, new, 1)
old = '''  PE_parse_boot_argn ("native-ufs-fix", &gUfsFix, sizeof (gUfsFix));'''
new = '''  PE_parse_boot_argn ("native-ufs-fix", &gUfsFix, sizeof (gUfsFix));
  PE_parse_boot_argn ("native-ufs-nois", &gNoIS, sizeof (gNoIS));'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('NativeUfs.cpp: gNoIS + boot arg')
PY

python3 - "$C" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'gNoIS' in t:
    print('already patched (header)')
    raise SystemExit(0)
old = '  uint32_t interrupt () { return read32 (gHost.hc, 0x20); }'
new = ('  // native-ufs-nois: a board-level workaround. Reading IS on this controller can stall the ABI,\n'
       '  // while the completion word in memory is enough for pollUfsTransfer (doorbell + OCS).\n'
       '  uint32_t interrupt () { return gNoIS ? 0U : read32 (gHost.hc, 0x20); }')
assert old in t, 'interrupt anchor'
p.write_text(t.replace(old, new, 1))
print('RootCommands.h: interrupt() honours gNoIS')
PY
grep -n 'gNoIS' "$F" "$C" | head -5
echo "NOIS_PATCH_DONE"
