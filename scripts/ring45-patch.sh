#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ring45-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-ring45"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'ring4:' in t:
    print('already patched')
    raise SystemExit(0)
old = '''      if (ring == 3) {'''
new = '''      if (ring == 4) {
        // Only UTRLDBR is read here: if the bit clears over time the controller did fetch the
        // request, and the earlier hangs came from something else (the IS read or the poll loop).
        uint32_t dbNow = 1;
        unsigned wait = 0;
        for (; wait < 20; wait++) {
          IODelay (1000);
          dbNow = read32 (gHost.hc, 0x58) & 1U;
          if (!dbNow) break;
        }
        panic ("NATIVE_UFS ring4: dbAfter=%u waits=%u (doorbell only)", dbNow, wait);
      }
      if (ring == 5) {
        // Doorbell, settle, then a single IS read: if this hangs, reading 0x20 is what stalls.
        IODelay (2000);
        const uint32_t isNow = read32 (gHost.hc, 0x20);
        panic ("NATIVE_UFS ring5: is=%08x (doorbell + IS read)", isNow);
      }
      if (ring == 3) {'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('ring=4 (doorbell-only wait) and ring=5 (settle + IS read) added')
PY
grep -n 'ring4:\|ring5:' "$F" | head -3
echo "RING45_PATCH_DONE"
