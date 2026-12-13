#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/report-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-report"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-report' in t:
    print('already patched')
    raise SystemExit(0)
anchor = '''  PE_parse_boot_argn ("native-ufs-panic", &gPanicOnFail, sizeof (gPanicOnFail));'''
assert anchor in t, 'anchor'
block = '''  {
    unsigned report = 0;
    PE_parse_boot_argn ("native-ufs-report", &report, sizeof (report));
    if (report) {
      // One boot, one screen: the pre-write register state, the bootloader's own descriptors, and a
      // single NOP rung against that list with completion read from memory only.
      if (!gDmaBias) {
        panic ("NATIVE_UFS report: bias not set (pass native-ufs-dma-bias in decimal)");
      }
      const uint32_t cap = read32 (gHost.hc, 0x00), ver = read32 (gHost.hc, 0x08);
      const uint32_t hcs = read32 (gHost.hc, 0x30), hce = read32 (gHost.hc, 0x34);
      const uint32_t is = read32 (gHost.hc, 0x20), ie = read32 (gHost.hc, 0x24);
      const uint32_t ba = read32 (gHost.hc, 0x50), bau = read32 (gHost.hc, 0x54);
      const uint32_t db = read32 (gHost.hc, 0x58), rsr = read32 (gHost.hc, 0x60);
      const uint32_t tmba = read32 (gHost.hc, 0x70), tmrsr = read32 (gHost.hc, 0x80);
      const uint32_t ahit = read32 (gHost.hc, 0x18);
      const uint64_t bus = (uint64_t (bau) << 32) | ba;
      OSSharedPtr<IOMemoryMap> listMap;
      const uintptr_t base = (bus && bus < 0x100000000ULL) ? mapPhys (bus + gDmaBias, 0x4000, listMap) : 0;
      uint32_t w[8] = { 0 }, c[8] = { 0 };
      uint64_t ucdBus = 0;
      if (base) {
        const volatile uint32_t *u = reinterpret_cast<const volatile uint32_t *> (base);
        for (unsigned i = 0; i < 8; i++) w[i] = u[i];
        ucdBus = (uint64_t (w[5]) << 32) | w[4];
        if (ucdBus && ucdBus < 0x100000000ULL) {
          OSSharedPtr<IOMemoryMap> ucdMap;
          const uintptr_t cv = mapPhys (ucdBus + gDmaBias, 0x1000, ucdMap);
          if (cv) {
            const volatile uint32_t *q = reinterpret_cast<const volatile uint32_t *> (cv);
            for (unsigned i = 0; i < 8; i++) c[i] = q[i];
          }
        }
      }
      uint32_t ocs = 0xff, loops = 0;
      if (base) {
        uint8_t *utrd = reinterpret_cast<uint8_t *> (base);
        uint8_t *ucd = reinterpret_cast<uint8_t *> (base + ufsSlotUcdOffset (0));
        const uint64_t ub = bus + ufsSlotUcdOffset (0);
        for (unsigned i = 0; i < 32; i++) utrd[i] = 0;
        for (unsigned i = 0; i < 128; i++) ucd[i] = 0;
        uint32_t *words = reinterpret_cast<uint32_t *> (utrd);
        words[0] = 0x10000000U;
        words[2] = 0x0fU;
        words[4] = static_cast<uint32_t> (ub);
        words[5] = static_cast<uint32_t> (ub >> 32);
        words[6] = (512U >> 2) | ((kRspOffset >> 2) << 16);
        words[7] = (kPrdtOffset >> 2) << 16;
        ucd[3] = 1;
        __asm__ volatile ("dsb sy" ::: "memory");
        hostWrite (0x58, 1);
        ocs = 0x0f;
        for (; loops < 500; loops++) {
          IODelay (200);
          __asm__ volatile ("dsb sy" ::: "memory");
          ocs = reinterpret_cast<volatile uint32_t *> (utrd)[2] & 0xffU;
          if (ocs != 0x0fU) break;
        }
      }
      panic ("NATIVE_UFS report\\n"
             "cap=%08x ver=%08x hcs=%08x hce=%08x is=%08x ie=%08x ahit=%08x\\n"
             "utrlba=%08x %08x db=%08x utrlsr=%08x utmrba=%08x utmrsr=%08x\\n"
             "utrd %08x %08x %08x %08x %08x %08x %08x %08x\\n"
             "ucd(bus %08x) %08x %08x %08x %08x %08x %08x %08x %08x\\n"
             "ring ocs=%02x loops=%u",
             cap, ver, hcs, hce, is, ie, ahit,
             ba, bau, db, rsr, tmba, tmrsr,
             w[0], w[1], w[2], w[3], w[4], w[5], w[6], w[7],
             uint32_t (ucdBus), c[0], c[1], c[2], c[3], c[4], c[5], c[6], c[7],
             ocs, loops);
    }
  }
'''
t = t.replace(anchor, block + anchor, 1)
p.write_text(t)
print('native-ufs-report=1 added (one screen, everything)')
PY
grep -n 'native-ufs-report' "$F" | head -2
echo "REPORT_PATCH_DONE"
