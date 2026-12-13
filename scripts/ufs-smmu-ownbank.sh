#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-smmu-ownbank.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/SmmuTakeover.h"
cp -f "$F" "$W/build-logs/SmmuTakeover.h.before-ownbank"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# 1. a flag for "we took the stream's own translating context bank over"
old = '  uint32_t smr = 0, s2cr = 0;'
new = '  uint32_t smr = 0, s2cr = 0;\n  bool ownBank = false;   // chenfeng: the stream\'s own translating bank, taken over'
assert old in t
t = t.replace(old, new, 1)

# 2. remember the stream's own bank when it already translates
old = '''      // chenfeng: the bootloader already maps our stream (smr mask 0).  Nothing else runs at this
      // point, so take that entry over and reprogram it below instead of demanding a bypass bank.
      p.reuse = true; p.slot = i;'''
new = '''      // chenfeng: the bootloader already maps our stream (smr mask 0).  Nothing else runs at this
      // point, so take that entry over and reprogram it below instead of demanding a bypass bank.
      p.reuse = true; p.slot = i;
      if ((s2cr & 3U) == 1U) {
        // The stream translates through its own context bank; reuse that bank rather than looking
        // for a free one, and disable its translation as part of the takeover.
        p.bank = s2cr & 0xffU;
        p.ownBank = true;
      }'''
assert old in t
t = t.replace(old, new, 1)

# 3. the bank-state check does not apply to a bank we are allowed to disable
old = '  if ((sctlr & 1) || (p.reuse && (sctlr || read(0x1000 + 4 * p.bank) != 0x10000 ||'
new = '  if (!p.ownBank && ((sctlr & 1) || (p.reuse && (sctlr || read(0x1000 + 4 * p.bank) != 0x10000 ||'
assert old in t
t = t.replace(old, new, 1)
old = '                                (read(0x1800 + 4 * p.bank) & ~1U)))) {'
new = '                                (read(0x1800 + 4 * p.bank) & ~1U))))) {'
assert old in t
t = t.replace(old, new, 1)

# 4. the configuration must program that bank even though it is "reused"
t = t.replace('  if (!p.reuse) write(cb, 0);',
              '  if (!p.reuse || p.ownBank) write(cb, 0);', 1)
t = t.replace('  if (!p.reuse) write(0x1000 + 4 * p.bank, 0x10000);',
              '  if (!p.reuse || p.ownBank) write(0x1000 + 4 * p.bank, 0x10000);', 1)
t = t.replace('  if (!p.reuse) {\n    write(0xc00 + 4 * p.slot, p.bank);',
              '  if (!p.reuse || p.ownBank) {\n    write(0xc00 + 4 * p.slot, p.bank);', 1)
p.write_text(t)
print('ownBank takeover added')
PY
grep -n 'ownBank' "$F" | head -10
echo "UFS_SMMU_OWNBANK_DONE"
