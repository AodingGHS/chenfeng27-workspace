#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-aq-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
t = t.replace('    const uint8_t *r = virt + ucdOffset + rspOffset;\n', '', 1)
p.write_text(t)
print('unused variable removed')
PY
grep -n 'adopt query: value' "$F" | head -2
echo "UFS_AQ_FIX_DONE"
