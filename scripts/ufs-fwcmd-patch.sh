#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-fwcmd-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-fwcmd"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-fwcmd' in t:
    print('already patched')
    raise SystemExit(0)
old = '''  {
    unsigned ring = 0;
    PE_parse_boot_argn ("native-ufs-ring", &ring, sizeof (ring));'''
new = '''  {
    unsigned fwcmd = 0;
    PE_parse_boot_argn ("native-ufs-fwcmd", &fwcmd, sizeof (fwcmd));
    if (fwcmd) {
      // Keep the firmware's published list and its UTRLBA/UTRLRSR untouched, but place our own NOP
      // command inside that list and ring it.  The CPU reaches the same memory through the kernel
      // physical address (bus + DRAM base); the controller keeps seeing bus addresses.
      const uint64_t bus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
      OSSharedPtr<IOMemoryMap> fwMap;
      const uintptr_t base = bus ? mapPhys (bus + gDmaBias, 0x4000, fwMap) : 0;
      if (!bus || !base) {
        panic ("NATIVE_UFS fwcmd: no firmware list bus=%llx base=%p", bus, reinterpret_cast<void *> (base));
      }
      gSlotGeom[0].utrd = reinterpret_cast<uint8_t *> (base);
      gSlotGeom[0].ucd = reinterpret_cast<uint8_t *> (base + ufsSlotUcdOffset (0));
      gSlotGeom[0].data = reinterpret_cast<uint8_t *> (base + ufsSlotDataOffset (0));
      gSlotGeom[0].ucdPhys = bus + ufsSlotUcdOffset (0);
      gSlotGeom[0].dataPhys = bus + ufsSlotDataOffset (0);
      gListUncached = true;                     // the mapping is uncached: no per-entry maintenance
      const IOReturn rc = hostNop ();
      panic ("NATIVE_UFS fwcmd: bus=%llx rc=%08x ocs=%02x db=%08x is=%08x\\n"
             "utrd0=%08x utrd2=%08x hcs=%08x",
             bus, static_cast<unsigned> (rc),
             *reinterpret_cast<volatile uint32_t *> (gSlotGeom[0].utrd + 8) & 0xff,
             read32 (gHost.hc, 0x58), read32 (gHost.hc, 0x20),
             *reinterpret_cast<volatile uint32_t *> (gSlotGeom[0].utrd),
             *reinterpret_cast<volatile uint32_t *> (gSlotGeom[0].utrd + 8),
             read32 (gHost.hc, 0x30));
    }
  }
  {
    unsigned ring = 0;
    PE_parse_boot_argn ("native-ufs-ring", &ring, sizeof (ring));'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-fwcmd=1 added')
PY
grep -n 'native-ufs-fwcmd' "$F" | head -2
echo "UFS_FWCMD_PATCH_DONE"
