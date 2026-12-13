#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-fwfmt-decl.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '  void adoptAndRead (unsigned level);'
new = '  void adoptAndRead (unsigned level);\n  void adoptFirmwareFormat (void);'
assert old in t
p.write_text(t.replace(old, new, 1))
print('declaration added')
PY
grep -n 'adoptFirmwareFormat' "$F" | head -3
echo "UFS_FWFMT_DECL_DONE"
