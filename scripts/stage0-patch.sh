#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/stage0-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-stage0"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'stage0:' in t:
    print('already patched')
    raise SystemExit(0)
old = '''    if (stage) {
      // Bisect the first submit: 1 prepares the descriptor only, 2 also rings the doorbell, and both
      // stop before any polling.  Whichever stage shows text is the last one that completed.
      const UfsSlot slot = ufsSlot (0);'''
new = '''    if (stage) {
      // Bisect the first submit: 0 stops right after the queue start (control), 1 prepares the
      // descriptor only, 2 also rings the doorbell.  Whichever stage shows text is the last one that
      // completed.
      if (stage == 0) {
        panic ("NATIVE_UFS stage0: queue started hcs=%08x ba=%08x db=%08x rsr=%08x",
               read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x50),
               read32 (gHost.hc, 0x58), read32 (gHost.hc, 0x60));
      }
      const UfsSlot slot = ufsSlot (0);'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('stage=0 control added')
PY
grep -n 'stage0:' "$F" | head -2
echo "STAGE0_PATCH_DONE"
