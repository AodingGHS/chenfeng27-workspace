#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ring78-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-ring78"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'ring7:' in t:
    print('already patched')
    raise SystemExit(0)
old = '''        const uint32_t dbNow = read32 (gHost.hc, 0x58) & 1U;
        panic ("NATIVE_UFS ring6: ocs=%02x loops=%u db=%u (memory completion only)",
               ocs, loops, dbNow);'''
new = '''        const uint32_t dbNow = read32 (gHost.hc, 0x58) & 1U;
        panic ("NATIVE_UFS ring6: ocs=%02x loops=%u db=%u (memory completion only)",
               ocs, loops, dbNow);
      }
      if (ring == 7) {
        // Same as ring 6 but with no MMIO read at all after the doorbell write: the only remaining
        // operations are the posted write and memory reads, so a hang here isolates the write.
        if (!gDmaBias) {
          panic ("NATIVE_UFS ring7: bias not set");
        }
        const uint64_t listBus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
        OSSharedPtr<IOMemoryMap> fwMap;
        const uintptr_t fwBase = (listBus && listBus < 0x100000000ULL)
                                   ? mapPhys (listBus + gDmaBias, 0x4000, fwMap) : 0;
        if (!fwBase) {
          panic ("NATIVE_UFS ring7: no firmware list bus=%llx", listBus);
        }
        uint8_t *utrd = reinterpret_cast<uint8_t *> (fwBase);
        uint8_t *ucd = reinterpret_cast<uint8_t *> (fwBase + ufsSlotUcdOffset (0));
        const uint64_t ucdBus = listBus + ufsSlotUcdOffset (0);
        for (unsigned i = 0; i < 32; i++) utrd[i] = 0;
        for (unsigned i = 0; i < 128; i++) ucd[i] = 0;
        uint32_t *words = reinterpret_cast<uint32_t *> (utrd);
        words[0] = 0x10000000U;
        words[2] = 0x0fU;
        words[4] = static_cast<uint32_t> (ucdBus);
        words[5] = static_cast<uint32_t> (ucdBus >> 32);
        words[6] = (512U >> 2) | ((kRspOffset >> 2) << 16);
        words[7] = (kPrdtOffset >> 2) << 16;
        ucd[3] = 1;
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
        panic ("NATIVE_UFS ring7: ocs=%02x loops=%u (write + memory only, no MMIO read)",
               ocs, loops);
      }
      if (ring == 8) {
        // Negative control: build the descriptor but never ring. The OCS word must stay at the 0x0f
        // sentinel, which proves the memory poll itself does not invent a completion.
        if (!gDmaBias) {
          panic ("NATIVE_UFS ring8: bias not set");
        }
        const uint64_t listBus = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
        OSSharedPtr<IOMemoryMap> fwMap;
        const uintptr_t fwBase = (listBus && listBus < 0x100000000ULL)
                                   ? mapPhys (listBus + gDmaBias, 0x4000, fwMap) : 0;
        if (!fwBase) {
          panic ("NATIVE_UFS ring8: no firmware list bus=%llx", listBus);
        }
        uint8_t *utrd = reinterpret_cast<uint8_t *> (fwBase);
        for (unsigned i = 0; i < 32; i++) utrd[i] = 0;
        reinterpret_cast<uint32_t *> (utrd)[2] = 0x0fU;
        uint32_t ocs = 0x0f;
        unsigned loops = 0;
        for (; loops < 50; loops++) {
          IODelay (200);
          __asm__ volatile ("dsb sy" ::: "memory");
          ocs = reinterpret_cast<volatile uint32_t *> (utrd)[2] & 0xffU;
          if (ocs != 0x0fU) break;
        }
        panic ("NATIVE_UFS ring8: ocs=%02x loops=%u (no doorbell, negative control)", ocs, loops);'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('ring=7 (no MMIO read at all) and ring=8 (negative control) added')
PY
grep -n 'ring7:\|ring8:' "$F" | head -3
echo "RING78_PATCH_DONE"
