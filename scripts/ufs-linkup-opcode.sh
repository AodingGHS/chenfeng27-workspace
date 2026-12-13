#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-linkup-opcode.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '    const int started = hostUic (0x16, 0, 0, 0, &code, &value);              // DME_LINK_STARTUP'
new = '    const int started = hostUic (0x07, 0, 0, 0, &code, &value);              // DME_LINK_STARTUP (UIC opcode 0x07)'
assert old in t, 'link startup opcode'
p.write_text(t.replace(old, new, 1))
print('UIC DME_LINK_STARTUP opcode: 0x16 -> 0x07')
PY
grep -n 'DME_LINK_STARTUP' "$F" | head -3
echo "UFS_LINKUP_OPCODE_DONE"
