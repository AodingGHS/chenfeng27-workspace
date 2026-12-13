#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-smmu-banks.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/SmmuTakeover.h"
cp -f "$F" "$W/build-logs/SmmuTakeover.h.before"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '  enum {kBankAttempts = 8};'
new = ('  // chenfeng: the UFS stream can already sit on a context bank far below the top few\n'
       '  // (the bootloader or the vendor OS mapped it there), so walk every bank the geometry\n'
       '  // allows instead of only the top eight.\n'
       '  enum {kBankAttempts = 32};')
assert old in t, 'kBankAttempts'
p.write_text(t.replace(old, new, 1))
print('kBankAttempts: 8 -> 32')
PY
grep -n 'kBankAttempts' "$F" | head -3
echo "UFS_SMMU_BANKS_DONE"
