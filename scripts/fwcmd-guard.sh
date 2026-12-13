#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fwcmd-guard.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'fwcmd: bias not set' in t:
    print('already guarded')
    raise SystemExit(0)
old = '''      const uint64_t bus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
      OSSharedPtr<IOMemoryMap> fwMap;
      const uintptr_t base = bus ? mapPhys (bus + gDmaBias, 0x4000, fwMap) : 0;'''
new = '''      if (!gDmaBias) {
        // Without the DRAM base the kernel physical address of the firmware list is unknown; mapping
        // the bus address directly would map unrelated memory and scribble on it.
        panic ("NATIVE_UFS fwcmd: bias not set, refusing to map bus=%08x", read32 (gHost.hc, 0x50));
      }
      const uint64_t bus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
      OSSharedPtr<IOMemoryMap> fwMap;
      const uintptr_t base = (bus && bus < 0x100000000ULL) ? mapPhys (bus + gDmaBias, 0x4000, fwMap) : 0;'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('fwcmd: bias + range guards added')
PY
grep -n 'bias not set' "$F" | head -2
echo "FWCMD_GUARD_DONE"
