#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-nopstep.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/RootCommands.h"
cp -f "$F" "$W/build-logs/RootCommands.h.before-nopstep"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''static IOReturn hostNop (void)
{
  const UfsSlot slot = ufsSlot (0);
  if (!hostClearUcd (slot)) return kIOReturnNotReady;
  slot.ucd[3] = 1;
  uint32_t ocs = 15;
  IOReturn result = hostSubmit (slot, 0, 0, 200000, &ocs);
  if (result != kIOReturnSuccess) return result;'''
new = '''static IOReturn hostNop (void)
{
  unsigned nopStep = 0;
  PE_parse_boot_argn ("native-ufs-nopstep", &nopStep, sizeof (nopStep));
  if (nopStep == 1) {
    panic ("NATIVE_UFS nop 1: entry is=%08x hcs=%08x db=%08x hce=%08x ba=%08x %08x",
           read32 (gHost.hc, 0x20), read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x58),
           read32 (gHost.hc, 0x34), read32 (gHost.hc, 0x50), read32 (gHost.hc, 0x54));
  }
  const UfsSlot slot = ufsSlot (0);
  if (!hostClearUcd (slot)) return kIOReturnNotReady;
  if (nopStep == 2) panic ("NATIVE_UFS nop 2: ucd cleared db=%08x is=%08x", read32 (gHost.hc, 0x58), read32 (gHost.hc, 0x20));
  slot.ucd[3] = 1;
  uint32_t ocs = 15;
  IOReturn result = hostSubmit (slot, 0, 0, 200000, &ocs);
  if (nopStep == 3) panic ("NATIVE_UFS nop 3: submitted result=%x ocs=%x is=%08x db=%08x", result, ocs,
                           read32 (gHost.hc, 0x20), read32 (gHost.hc, 0x58));
  if (result != kIOReturnSuccess) return result;'''
assert old in t, 'hostNop'
p.write_text(t.replace(old, new, 1))
print('nop steps 1/2/3 added')
PY
grep -n 'nop 1\|nop 2\|nop 3' "$F" | head -5
echo "UFS_NOPSTEP_DONE"
