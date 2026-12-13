#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-aq-fix2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('    uint32_t before = 0xdead0001U, after = 0xdead0002U, resp = 0;',
              '    uint32_t before = 0xdead0001U, resp = 0;', 1)
p.write_text(t)
print('unused variable after removed')
PY
grep -n 'before = 0xdead0001U' "$F" | head -2
echo "UFS_AQ_FIX2_DONE"
