#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fwdump-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-fwdump"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-fwdump' in t:
    print('already patched')
    raise SystemExit(0)
anchor = '''  PE_parse_boot_argn ("native-ufs-nostop", &gNoStop, sizeof (gNoStop));'''
assert anchor in t, 'anchor'
block = '''  {
    unsigned fwdump = 0;
    PE_parse_boot_argn ("native-ufs-fwdump", &fwdump, sizeof (fwdump));
    if (fwdump) {
      // Dump the bootloader's own request descriptor and command descriptor: this is the exact,
      // known-good UTRD/UCD the controller accepted, so our construction can be compared with it.
      if (!gDmaBias) {
        panic ("NATIVE_UFS fwdump: bias not set, refusing to map bus=%08x", read32 (gHost.hc, 0x50));
      }
      const uint64_t bus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
      OSSharedPtr<IOMemoryMap> listMap, ucdMap;
      const uintptr_t base = (bus && bus < 0x100000000ULL) ? mapPhys (bus + gDmaBias, 0x4000, listMap) : 0;
      if (!base) {
        panic ("NATIVE_UFS fwdump: no list bus=%llx", bus);
      }
      const volatile uint32_t *u = reinterpret_cast<const volatile uint32_t *> (base);
      const uint64_t ucdBus = (uint64_t (u[5]) << 32) | u[4];
      const uintptr_t ucd = (ucdBus && ucdBus < 0x100000000ULL)
                              ? mapPhys (ucdBus + gDmaBias, 0x1000, ucdMap) : 0;
      const volatile uint32_t *c = reinterpret_cast<const volatile uint32_t *> (ucd);
      panic ("NATIVE_UFS fwdump\\n"
             "bus=%llx utrd=%08x %08x %08x %08x\\n"
             "%08x %08x %08x %08x\\n"
             "ucdbus=%llx ucd=%08x %08x %08x %08x %08x %08x %08x %08x",
             bus, u[0], u[1], u[2], u[3], u[4], u[5], u[6], u[7], ucdBus,
             c ? c[0] : 0, c ? c[1] : 0, c ? c[2] : 0, c ? c[3] : 0,
             c ? c[4] : 0, c ? c[5] : 0, c ? c[6] : 0, c ? c[7] : 0);
    }
  }
'''
t = t.replace(anchor, block + anchor, 1)
p.write_text(t)
print('native-ufs-fwdump=1 added')
PY
grep -n 'native-ufs-fwdump' "$F" | head -2
echo "FWDUMP_PATCH_DONE"
