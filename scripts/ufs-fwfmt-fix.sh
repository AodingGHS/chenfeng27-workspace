#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-fwfmt-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

block = '''static uint32_t getBe32Store (const uint8_t *at)
{
  return (uint32_t (at[0]) << 24) | (uint32_t (at[1]) << 16) | (uint32_t (at[2]) << 8) | at[3];
}

'''
assert block in t
t = t.replace(block, '', 1)

anchor = 'static volatile unsigned gLastStep = 0xffffffffU;   // last hostTrace step, for the watchdog'
assert anchor in t
t = t.replace(anchor, anchor + '\n' + block.rstrip('\n'), 1)
p.write_text(t)
print('getBe32Store moved to the top of the file')
PY
grep -n 'getBe32Store' "$F" | head -4
echo "UFS_FWFMT_FIX_DONE"
