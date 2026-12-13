#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/nostop-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
Q="$HOME/chenfeng-local/drivers/NativeUfs/RootQueue.h"
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$Q" "$W/build-logs/RootQueue.h.before-nostop"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-nostop"

python3 - "$Q" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'gNoStop' in t:
    print('already patched')
    raise SystemExit(0)
old = '''static bool hostStopQueue (const char **why)
{'''
new = '''// native-ufs-nostop: leave the list running and only repoint UTRLBA (a deliberate spec violation,
// used once to prove whether the stop/start sequence is what breaks the controller).
static unsigned gNoStop = 0;

static bool hostStopQueue (const char **why)
{'''
assert old in t
t = t.replace(old, new, 1)

old = '''  hostWrite (0x24, 0);
  // UTRLRSR (0x60): the UTP Transfer Request List Run-Stop register. 0 stops the list; the controller
  // clears bit 0 when the list is stopped. (0x5C is UTRLCLR and 0x70 is UTMRLBA - not this register.)
  hostWrite (0x60, 0);
  if (!hostWaitRegister (0x60, 1, 0)) {
    recordTransport (kIOReturnTimeout, 15);
    *why = "request list stop";
    return false;
  }
  return true;'''
new = '''  hostWrite (0x24, 0);
  // UTRLRSR (0x60): the UTP Transfer Request List Run-Stop register. 0 stops the list; the controller
  // clears bit 0 when the list is stopped. (0x5C is UTRLCLR and 0x70 is UTMRLBA - not this register.)
  if (!gNoStop) {
    hostWrite (0x60, 0);
    if (!hostWaitRegister (0x60, 1, 0)) {
      recordTransport (kIOReturnTimeout, 15);
      *why = "request list stop";
      return false;
    }
  }
  return true;'''
assert old in t, 'stop body'
t = t.replace(old, new, 1)

old = '''  hostWrite (0x60, 1);
  if (!hostWaitRegister (0x60, 1, 1) || !hostWaitRegister (0x30, 3, 3)) {
    recordTransport (kIOReturnTimeout, 15);
    *why = "request list ready";
    return false;
  }'''
new = '''  if (!gNoStop) {
    hostWrite (0x60, 1);
    if (!hostWaitRegister (0x60, 1, 1) || !hostWaitRegister (0x30, 3, 3)) {
      recordTransport (kIOReturnTimeout, 15);
      *why = "request list ready";
      return false;
    }
  }
  return true;'''
assert old in t, 'start body'
t = t.replace(old, new, 1)
# remove the now-duplicated trailing "return true;" if it became adjacent
t = t.replace('''  }
  return true;
  return true;''', '''  }
  return true;''')
p.write_text(t)
print('RootQueue.h: native-ufs-nostop support added')
PY

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-nostop' in t:
    print('already parsed')
    raise SystemExit(0)
old = '''  gRootDiagnostic.stage = "SMMU and request list";
  if (!hostStopQueue (why)) return false;'''
new = '''  PE_parse_boot_argn ("native-ufs-nostop", &gNoStop, sizeof (gNoStop));
  gRootDiagnostic.stage = "SMMU and request list";
  if (!hostStopQueue (why)) return false;'''
assert old in t
p.write_text(t.replace(old, new, 1))
print('NativeUfs.cpp: native-ufs-nostop parsed before the queue stop')
PY
grep -n 'gNoStop' "$Q" "$F" | head -6
echo "NOSTOP_PATCH_DONE"
