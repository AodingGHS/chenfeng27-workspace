#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adopt-fix2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-adoptfix2"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'adopt fix: every descriptor pointer' in t:
    print('already patched')
    raise SystemExit(0)
old = '''    for (unsigned s = 0; s < kSlots; ++s) {
      if (s < regionSlots) gSlotGeom[s].utrd = reinterpret_cast<uint8_t *> (gAdoptVirt + 32 * s);
    }'''
new = '''    // adopt fix: every descriptor pointer is set explicitly here.  The UTRDs live in the
    // bootloader's page; the UCD and data areas stay in our own buffer, addressed both by kernel
    // pointer (for the CPU) and by bus address (for the descriptors).
    for (unsigned s = 0; s < kSlots; ++s) {
      if (s >= regionSlots) continue;
      gSlotGeom[s].utrd = reinterpret_cast<uint8_t *> (gAdoptVirt + 32 * s);
      gSlotGeom[s].ucd = gHost.virt + ufsSlotUcdOffset (s);
      gSlotGeom[s].ucdPhys = gHost.phys + ufsSlotUcdOffset (s);
      gSlotGeom[s].data = gHost.virt + ufsSlotDataOffset (s);
      gSlotGeom[s].dataPhys = gHost.phys + ufsSlotDataOffset (s);
    }'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('adopt: all slot pointers set explicitly')
PY
grep -n 'adopt fix: every descriptor pointer' "$F" | head -2
echo "ADOPT_FIX2_DONE"
