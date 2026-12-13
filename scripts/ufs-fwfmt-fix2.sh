#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-fwfmt-fix2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
n = t.count('cacheCivac (virt, 16384)')
t = t.replace('cacheCivac (virt, 16384)', 'cacheClean (virt, 16384)')
p.write_text(t)
print('replaced', n, 'cacheCivac calls with cacheClean')
PY
grep -n 'cacheClean (virt, 16384)' "$F" | head -4
echo "UFS_FWFMT_FIX2_DONE"
