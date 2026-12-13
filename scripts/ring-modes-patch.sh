#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ring-modes-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-ringmodes"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'ring2:' in t:
    print('already patched')
    raise SystemExit(0)
old = '''      hostWrite (0x20, isBefore);            // clear stale status
      hostWrite (0x58, 1);                   // ring slot 0 of the firmware's list
      unsigned loops = 0;'''
new = '''      hostWrite (0x20, isBefore);            // clear stale status
      hostWrite (0x58, 1);                   // ring slot 0 of the firmware's list
      if (ring == 2) {
        // No dsb and no polling: a single read forces the write through the interconnect.  If this
        // line hangs, the write itself is what stalls; if it returns, the write was accepted.
        const uint32_t dbNow = read32 (gHost.hc, 0x58);
        panic ("NATIVE_UFS ring2: db=%u hcs=%08x utrlsr=%08x",
               dbNow & 1U, read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x60));
      }
      if (ring == 3) {
        // Same, but read the interrupt status instead of the doorbell.
        const uint32_t isNow = read32 (gHost.hc, 0x20);
        panic ("NATIVE_UFS ring3: is=%08x hcs=%08x", isNow, read32 (gHost.hc, 0x30));
      }
      unsigned loops = 0;'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('ring modes 2 (read doorbell) and 3 (read IS) added')
PY
grep -n 'ring2:\|ring3:' "$F" | head -3
echo "RING_MODES_DONE"
