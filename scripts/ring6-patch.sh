#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ring6-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-ring6"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'ring6:' in t:
    print('already patched')
    raise SystemExit(0)
old = '''      if (ring == 4) {'''
new = '''      if (ring == 6) {
        // Completion is observed purely through memory: our own NOP descriptor is placed in the
        // firmware's list, dword 2 starts at the 0x0f sentinel and the controller overwrites OCS on
        // completion.  No IS read is involved, so a stall here cannot be blamed on 0x20.
        if (!gDmaBias) {
          panic ("NATIVE_UFS ring6: bias not set");
        }
        const uint64_t listBus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
        OSSharedPtr<IOMemoryMap> fwMap;
        const uintptr_t fwBase = (listBus && listBus < 0x100000000ULL)
                                   ? mapPhys (listBus + gDmaBias, 0x4000, fwMap) : 0;
        if (!fwBase) {
          panic ("NATIVE_UFS ring6: no firmware list bus=%llx", listBus);
        }
        uint8_t *utrd = reinterpret_cast<uint8_t *> (fwBase);
        uint8_t *ucd = reinterpret_cast<uint8_t *> (fwBase + ufsSlotUcdOffset (0));
        const uint64_t ucdBus = listBus + ufsSlotUcdOffset (0);
        for (unsigned i = 0; i < 32; i++) utrd[i] = 0;
        for (unsigned i = 0; i < 128; i++) ucd[i] = 0;
        uint32_t *words = reinterpret_cast<uint32_t *> (utrd);
        words[0] = 0x10000000U;                       // UTP command type 1, no data
        words[2] = 0x0fU;                             // OCS sentinel; the controller overwrites it
        words[4] = static_cast<uint32_t> (ucdBus);
        words[5] = static_cast<uint32_t> (ucdBus >> 32);
        words[6] = (512U >> 2) | ((kRspOffset >> 2) << 16);
        words[7] = (kPrdtOffset >> 2) << 16;
        ucd[3] = 1;                                   // NOP OUT
        __asm__ volatile ("dsb sy" ::: "memory");
        hostWrite (0x58, 1);
        uint32_t ocs = 0x0f;
        unsigned loops = 0;
        for (; loops < 500; loops++) {
          IODelay (200);
          __asm__ volatile ("dsb sy" ::: "memory");
          ocs = reinterpret_cast<volatile uint32_t *> (utrd)[2] & 0xffU;
          if (ocs != 0x0fU) break;
        }
        const uint32_t dbNow = read32 (gHost.hc, 0x58) & 1U;
        panic ("NATIVE_UFS ring6: ocs=%02x loops=%u db=%u (memory completion only)",
               ocs, loops, dbNow);
      }
      if (ring == 4) {'''
assert old in t, 'anchor'
t = t.replace(old, new, 1)
# small helper: the firmware list's bus address, used by ring6 and fwdump
old2 = '''  {
    unsigned ring = 0;
    PE_parse_boot_argn ("native-ufs-ring", &ring, sizeof (ring));'''
new2 = '''  {
    unsigned ring = 0;
    PE_parse_boot_argn ("native-ufs-ring", &ring, sizeof (ring));'''
p.write_text(t)
print('ring=6 (memory-only completion polling) added')
PY
grep -n 'ring6:' "$F" | head -3
echo "RING6_PATCH_DONE"
