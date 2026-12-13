#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/utrlrsr-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/RootQueue.h"
cp -f "$F" "$W/build-logs/RootQueue.h.before-utrlrsr"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'UTRLRSR' in t:
    print('already patched')
    raise SystemExit(0)

# Stop: UTRLRSR is 0x5C. 0x60 is UTMRLBA (the task-management list base), never a status register.
old = '''  hostWrite (0x24, 0);
  hostWrite (0x60, 0);
  if (!hostWaitRegister (0x60, 1, 0)) {
    recordTransport (kIOReturnTimeout, 15);
    *why = "request list stop";
    return false;
  }'''
new = '''  hostWrite (0x24, 0);
  // UTRLRSR (0x5C): 0 tells the controller the request list is no longer ready. 0x60 is UTMRLBA,
  // the task-management list base address, which must not be used as a status register.
  hostWrite (0x5c, 0);
  if (!hostWaitRegister (0x5c, 1, 0)) {
    recordTransport (kIOReturnTimeout, 15);
    *why = "request list stop";
    return false;
  }'''
assert old in t, 'stop anchor'
t = t.replace(old, new, 1)

# Start: publish the list, then raise UTRLRSR and wait for the controller to acknowledge it.
old = '''  hostWrite (0x20, gRootDiagnostic.isBefore);
  hostWrite (0x60, 1);
  if (!hostWaitRegister (0x60, 1, 1) || !hostWaitRegister (0x30, 3, 3)) {
    recordTransport (kIOReturnTimeout, 15);
    *why = "request list ready";
    return false;
  }'''
new = '''  hostWrite (0x20, gRootDiagnostic.isBefore);
  // UTRLRSR (0x5C) is what makes the doorbell legal: without it the controller never accepts a
  // transfer request, and writing UTRLDB stalls the register interface.  UTMRLBA (0x60) is a
  // different register entirely (task-management list base), which the old code clobbered with 1.
  hostWrite (0x5c, 1);
  if (!hostWaitRegister (0x5c, 1, 1) || !hostWaitRegister (0x30, 3, 3)) {
    recordTransport (kIOReturnTimeout, 15);
    *why = "request list ready";
    return false;
  }'''
assert old in t, 'start anchor'
t = t.replace(old, new, 1)
p.write_text(t)
print('RootQueue.h: UTRLRSR (0x5C) used for list ready/stop; UTMRLBA no longer clobbered')
PY
grep -n '0x5c\|UTRLRSR' "$F" | head -6
echo "UTRLRSR_FIX_DONE"
