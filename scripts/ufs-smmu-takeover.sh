#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-smmu-takeover.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/SmmuTakeover.h"
cp -f "$F" "$W/build-logs/SmmuTakeover.h.before-takeover"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''    if (match) {
      ++matches;
      if (matches > 1 || mask || !ourBank) {
        p.slot = i; p.smr = smr; p.s2cr = s2cr;
        p.error = "conflicting UFS stream mapping"; return p;
      }
      p.reuse = true; p.slot = i;
    } else if (ourBank) {'''
new = '''    if (match) {
      ++matches;
      if (matches > 1 || mask) {
        p.slot = i; p.smr = smr; p.s2cr = s2cr;
        p.error = "conflicting UFS stream mapping"; return p;
      }
      // chenfeng: the bootloader already maps our stream (smr mask 0).  Nothing else runs at this
      // point, so take that entry over and reprogram it below instead of demanding a bypass bank.
      p.reuse = true; p.slot = i;
    } else if (ourBank) {'''
assert old in t, 'match block'
p.write_text(t.replace(old, new, 1))
print('matching stream entries are now taken over')
PY
grep -n -A6 'if (match) {' "$F" | head -12
echo "UFS_SMMU_TAKEOVER_DONE"
