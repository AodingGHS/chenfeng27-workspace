#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-wait-bound.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-waitbound"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''static void hostWaitCompletion (unsigned slot, uint32_t seen, uint64_t started)
{'''
new = '''static volatile uint64_t gWaitCalls = 0;
static void hostWaitCompletion (unsigned slot, uint32_t seen, uint64_t started)
{
  // chenfeng bring-up: bound the wait so a command that never completes reports the controller
  // state instead of hanging the boot silently.
  if (++gWaitCalls > 20000000ULL) {
    panic ("NATIVE_UFS wait: slot=%u seen=%x is=%x hcs=%x utrldb=%x utrlba=%x hce=%x",
           slot, seen, read32 (gHost.hc, 0x20), read32 (gHost.hc, 0x30),
           read32 (gHost.hc, 0x58), read32 (gHost.hc, 0x50), read32 (gHost.hc, 0x34));
  }'''
assert old in t, 'hostWaitCompletion'
p.write_text(t.replace(old, new, 1))
print('wait bound added (20M calls)')
PY
grep -n 'gWaitCalls' "$F" | head -4
echo "UFS_WAIT_BOUND_DONE"
