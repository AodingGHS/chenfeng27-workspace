#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-autocode-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys, re
p = pathlib.Path(sys.argv[1])
t = p.read_text()
start = t.find('// Auto-report: instead of halting on the panic screen')
end = t.find('static void hostTrace (unsigned step, const char *name)')
assert start != -1 and end > start, 'block bounds'
block = t[start:end]
t = t[:start] + t[end:]
anchor = 'void NativeUfs::adoptFirmwareFormat (void)'
assert anchor in t, 'adoptFirmwareFormat anchor'
t = t.replace(anchor, block + anchor, 1)
p.write_text(t)
print('auto-report block moved before adoptFirmwareFormat')
PY
grep -n 'probeReport\|static bool autoMode\|adoptFirmwareFormat (void)' "$F" | head -6
echo "UFS_AUTOCODE_FIX_DONE"
