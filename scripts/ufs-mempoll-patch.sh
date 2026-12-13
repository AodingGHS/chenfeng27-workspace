#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-mempoll-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/RootCommands.h"
cp -f "$F" "$W/build-logs/RootCommands.h.before-mempoll"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

old = '''struct HardwareTransferPort {
  const UfsSlot &slot;
  uint64_t deadline;
  uint32_t seen = 0;
  uint64_t started = mach_absolute_time ();   // when the wait began: the port polls first and sleeps only past its spin budget
  uint32_t doorbell () { seen = hostCompletionCount (slot.index); return (read32 (gHost.hc, 0x58) & slot.bit) ? 1U : 0U; }
  uint32_t interrupt () { return read32 (gHost.hc, 0x20); }'''
new = '''// native-ufs-mempoll=1: decide completion from the descriptor's own OCS field in memory and never
// read the controller again (the reads are what stalls on this board after a submission).
static unsigned gMemPollMode = 2;   // 2 = not parsed yet
static bool memPoll (void)
{
  if (gMemPollMode == 2) {
    unsigned value = 0;
    PE_parse_boot_argn ("native-ufs-mempoll", &value, sizeof (value));
    gMemPollMode = value;
  }
  return gMemPollMode != 0;
}

struct HardwareTransferPort {
  const UfsSlot &slot;
  uint64_t deadline;
  uint32_t seen = 0;
  uint64_t started = mach_absolute_time ();   // when the wait began: the port polls first and sleeps only past its spin budget
  uint32_t doorbell () {
    if (memPoll ()) return 0;                 // pretend the entry is free: completion comes from OCS
    seen = hostCompletionCount (slot.index);
    return (read32 (gHost.hc, 0x58) & slot.bit) ? 1U : 0U;
  }
  uint32_t interrupt () { return memPoll () ? 0 : read32 (gHost.hc, 0x20); }'''
assert old in t, 'port'
t = t.replace(old, new, 1)

old = '''  bool expired () { return mach_absolute_time () >= deadline; }
  void delay () { hostWaitCompletion (slot.index, seen, started); }'''
new = '''  bool expired () { return mach_absolute_time () >= deadline; }
  void delay () {
    if (memPoll ()) { IODelay (50); return; }
    hostWaitCompletion (slot.index, seen, started);
  }'''
assert old in t, 'delay'
t = t.replace(old, new, 1)
p.write_text(t)
print('native-ufs-mempoll=1 added to the transfer port')
PY
grep -n 'memPoll' "$F" | head -6
echo "UFS_MEMPOLL_PATCH_DONE"
