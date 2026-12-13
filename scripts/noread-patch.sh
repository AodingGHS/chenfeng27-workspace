#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/noread-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
C="$HOME/chenfeng-local/drivers/NativeUfs/RootCommands.h"
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$C" "$W/build-logs/RootCommands.h.before-noread"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-noread"
python3 - "$C" "$F" <<'PY'
import pathlib, sys
c, f = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])

t = c.read_text()
if 'gNoRead' in t:
    print('RootCommands.h already patched')
else:
    old = 'static unsigned gNoIS = 0;'
    new = ('static unsigned gNoIS = 0;\n'
           '// native-ufs-noread: touch no MMIO at all between the doorbell write and the completion, so a\n'
           '// hang inside the poll loop cannot be an MMIO access.\n'
           'static unsigned gNoRead = 0;')
    assert old in t, 'gNoIS anchor'
    t = t.replace(old, new, 1)
    old = '  uint32_t doorbell () { seen = hostCompletionCount (slot.index); return (read32 (gHost.hc, 0x58) & slot.bit) ? 1U : 0U; }'
    new = ('  uint32_t doorbell () {\n'
           '    seen = hostCompletionCount (slot.index);\n'
           '    if (gNoRead) return 0U;                  // fall through to the OCS check instead\n'
           '    return (read32 (gHost.hc, 0x58) & slot.bit) ? 1U : 0U;\n'
           '  }')
    assert old in t, 'doorbell anchor'
    t = t.replace(old, new, 1)
    old = '  uint32_t interrupt () { return gNoIS ? 0U : read32 (gHost.hc, 0x20); }'
    new = '  uint32_t interrupt () { return (gNoIS || gNoRead) ? 0U : read32 (gHost.hc, 0x20); }'
    assert old in t, 'interrupt anchor'
    t = t.replace(old, new, 1)
    c.write_text(t)
    print('RootCommands.h: gNoRead added')

t = f.read_text()
if 'native-ufs-noread' in t:
    print('NativeUfs.cpp already patched')
else:
    anchor = '  PE_parse_boot_argn ("native-ufs-pollcap", &gPollLimit, sizeof (gPollLimit));'
    assert anchor in t, 'pollcap anchor'
    t = t.replace(anchor, anchor + '\n  PE_parse_boot_argn ("native-ufs-noread", &gNoRead, sizeof (gNoRead));', 1)
    f.write_text(t)
    print('NativeUfs.cpp: native-ufs-noread parsed')
PY
grep -n 'gNoRead' "$C" "$F" | head -5
echo "NOREAD_PATCH_DONE"
