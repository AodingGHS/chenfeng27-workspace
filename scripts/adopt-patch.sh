#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adopt-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
Q="$HOME/chenfeng-local/drivers/NativeUfs/RootQueue.h"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-adopt"
cp -f "$Q" "$W/build-logs/RootQueue.h.before-adopt"

python3 - "$Q" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'gAdoptList' in t:
    print('already patched (RootQueue.h)')
    raise SystemExit(0)
old = '''static unsigned gNoStop = 0;'''
new = ('static unsigned gNoStop = 0;\n'
       '// native-ufs-adopt: keep the bootloader\'s request list exactly as it is - no stop, no restart, no\n'
       '// UTRLBA write.  Stopping the list is what breaks this controller.\n'
       'static unsigned gAdoptList = 0;')
assert old in t
t = t.replace(old, new, 1)

old = '''static bool hostStopQueue (const char **why)
{'''
new = '''static bool hostStopQueue (const char **why)
{
  if (gAdoptList) {
    // Leave the published list alone; the firmware left no outstanding request.
    return true;
  }'''
assert old in t
t = t.replace(old, new, 1)

old = '''static bool hostStartQueue (const char **why)
{'''
new = '''static bool hostStartQueue (const char **why)
{
  if (gAdoptList) {
    if (!(read32 (gHost.hc, 0x60) & 1U)) {
      *why = "adopted list not running";
      return false;
    }
    return true;
  }'''
assert old in t
t = t.replace(old, new, 1)
p.write_text(t)
print('RootQueue.h: gAdoptList short-circuits stop/start')
PY

python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-adopt' in t:
    print('already patched (NativeUfs.cpp)')
    raise SystemExit(0)

# keep the firmware list mapping alive for the whole life of the driver
old = 'static unsigned gUfsFix = 0;'
new = ('static OSSharedPtr<IOMemoryMap> gAdoptMap;\n'
       'static unsigned gUfsFix = 0;')
assert old in t
t = t.replace(old, new, 1)

# parse + map right after the DMA buffer is finalised (gDmaBias is known there)
old = '''  if (!gHost.virt || !gHost.lock) {'''
new = '''  {
    unsigned adopt = 0;
    PE_parse_boot_argn ("native-ufs-adopt", &adopt, sizeof (adopt));
    if (adopt) {
      const uint64_t bus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
      if (!gDmaBias) panic ("NATIVE_UFS adopt: bias not set");
      if (!bus || bus >= 0x100000000ULL) panic ("NATIVE_UFS adopt: bad list bus=%llx", bus);
      const uintptr_t virt = mapPhys (bus + gDmaBias, 0x1000, gAdoptMap);
      if (!virt) panic ("NATIVE_UFS adopt: cannot map the firmware list bus=%llx", bus);
      gAdoptList = 1;
      gAdoptVirt = virt;
    }
  }
  if (!gHost.virt || !gHost.lock) {'''
assert old in t, 'dma anchor'
t = t.replace(old, new, 1)

# override the request-list entries: keep the firmware's page, our descriptors elsewhere
old = '''  hostSlotGeometryRegionA (regionSlots);
  hostSlotsInit (regionSlots, gHost.lock);'''
new = '''  hostSlotGeometryRegionA (regionSlots);
  if (gAdoptList) {
    // The UTRDs live in the bootloader's published page; the UCDs and data areas stay in our buffer,
    // which the descriptors can point at from anywhere.
    for (unsigned s = 0; s < kSlots; ++s) {
      if (s < regionSlots) gSlotGeom[s].utrd = reinterpret_cast<uint8_t *> (gAdoptVirt + 32 * s);
    }
    gListUncached = true;                 // the mapped page is uncached: no per-entry maintenance
    native_ufs_list_mode = 2;
  }
  hostSlotsInit (regionSlots, gHost.lock);'''
assert old in t, 'geometry anchor'
t = t.replace(old, new, 1)
p.write_text(t)
print('NativeUfs.cpp: native-ufs-adopt mapped and applied')
PY
grep -n 'gAdoptList\|gAdoptVirt\|native-ufs-adopt' "$Q" "$F" | head -8
echo "ADOPT_PATCH_DONE"
