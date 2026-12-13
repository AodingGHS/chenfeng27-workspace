#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/revert-utrlrsr.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== revert RootQueue.h to the correct UTRLRSR (0x60) usage ==="
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/chenfeng-local/drivers/NativeUfs/RootQueue.h')
t = p.read_text()
t = t.replace('''  // UTRLRSR (0x5C): 0 tells the controller the request list is no longer ready. 0x60 is UTMRLBA,
  // the task-management list base address, which must not be used as a status register.
  hostWrite (0x5c, 0);
  if (!hostWaitRegister (0x5c, 1, 0)) {''',
'''  // UTRLRSR (0x60): the UTP Transfer Request List Run-Stop register. 0 stops the list; the controller
  // clears bit 0 when the list is stopped. (0x5C is UTRLCLR and 0x70 is UTMRLBA - not this register.)
  hostWrite (0x60, 0);
  if (!hostWaitRegister (0x60, 1, 0)) {''')
t = t.replace('''  // UTRLRSR (0x5C) is what makes the doorbell legal: without it the controller never accepts a
  // transfer request, and writing UTRLDB stalls the register interface.  UTMRLBA (0x60) is a
  // different register entirely (task-management list base), which the old code clobbered with 1.
  hostWrite (0x5c, 1);
  if (!hostWaitRegister (0x5c, 1, 1) || !hostWaitRegister (0x30, 3, 3)) {''',
'''  // UTRLRSR (0x60) = 1 publishes the list; the controller reads back 1 once it accepts requests.
  hostWrite (0x60, 1);
  if (!hostWaitRegister (0x60, 1, 1) || !hostWaitRegister (0x30, 3, 3)) {''')
p.write_text(t)
print('RootQueue.h reverted to 0x60')
PY
grep -n 'hostWrite (0x60\|hostWaitRegister (0x60' /home/sx/chenfeng-local/drivers/NativeUfs/RootQueue.h | head -4

echo
echo "=== revert adoptAndRead (0x5C -> 0x60, 0x68 -> 0x78) ==="
python3 - <<'PY'
import pathlib
p = pathlib.Path('/home/sx/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp')
t = p.read_text()
t = t.replace('write32 (hc, 0x5c, 0);            // UTRLRSR = 0: stop the firmware\'s request list',
              'write32 (hc, 0x60, 0);            // UTRLRSR = 0: stop the firmware\'s request list')
t = t.replace('while ((read32 (hc, 0x5c) & 1) && stopLoops--) IODelay (10);',
              'while ((read32 (hc, 0x60) & 1) && stopLoops--) IODelay (10);')
t = t.replace('if (read32 (hc, 0x5c) & 1) panic ("NATIVE_UFS adopt: request list did not stop");',
              'if (read32 (hc, 0x60) & 1) panic ("NATIVE_UFS adopt: request list did not stop");')
t = t.replace('write32 (hc, 0x5c, 1);            // UTRLRSR = 1: publish the new list',
              'write32 (hc, 0x60, 1);            // UTRLRSR = 1: publish the new list')
t = t.replace('if (doorbellBefore != 0 || read32 (hc, 0x68) != 0) {',
              'if (doorbellBefore != 0 || read32 (hc, 0x78) != 0) {')
# the regdump labels: 0x60 is UTRLRSR, 0x70..0x80 are the task-management registers
t = t.replace('"utmrlba=%08x %08x utmrldb=%08x utmrlrsr=%08x\\n"',
              '"utmrlba=%08x %08x utmrldb=%08x utmrlrsr=%08x\\n"   // 0x70/0x74/0x78/0x80')
t = t.replace('''             read32 (gHost.hc, 0x60), read32 (gHost.hc, 0x64),
             read32 (gHost.hc, 0x68), read32 (gHost.hc, 0x6c),''',
'''             read32 (gHost.hc, 0x70), read32 (gHost.hc, 0x74),
             read32 (gHost.hc, 0x78), read32 (gHost.hc, 0x80),''')
t = t.replace('''             "utrle=%08x utrlrsr=%08x ucrdy=%08x\\n"''',
              '''             "utrlrsr=%08x utrlclr=%08x\\n"''')
t = t.replace('''             read32 (gHost.hc, 0x58), read32 (gHost.hc, 0x5c),''',
              '''             read32 (gHost.hc, 0x60), read32 (gHost.hc, 0x5c),''')
p.write_text(t)
print('NativeUfs.cpp reverted')
PY
grep -n 'write32 (hc, 0x60\|read32 (hc, 0x78' /home/sx/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp | head -5
echo "REVERT_UTRLRSR_DONE"
