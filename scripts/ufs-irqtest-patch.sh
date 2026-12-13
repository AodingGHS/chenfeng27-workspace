#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-irqtest-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-irqtest"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;'''
new = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;
  {
    unsigned irqTest = 0;
    PE_parse_boot_argn ("native-ufs-irqtest", &irqTest, sizeof (irqTest));
    if (irqTest) {
      // Submit a NOP and wait for the completion interrupt only: no controller MMIO read after the
      // doorbell, so a doorbell write that stalls and a status read that stalls are different events.
      const uint64_t list = gUtrlPhys ? gUtrlPhys : gHost.phys;
      hostEnableInterrupt ();
      uint8_t *utrd = reinterpret_cast<uint8_t *> (gHost.virt);
      uint8_t *ucd = utrd + kUcdOffset;
      const uint64_t ucdPhys = list + kUcdOffset;
      for (unsigned i = 0; i < 32; i++) utrd[i] = 0;
      for (unsigned i = 0; i < 128; i++) ucd[i] = 0;
      *reinterpret_cast<uint32_t *> (utrd + 0) = 0x10000000U | (1U << 24);
      *reinterpret_cast<uint32_t *> (utrd + 8) = 0x0fU;
      *reinterpret_cast<uint32_t *> (utrd + 16) = static_cast<uint32_t> (ucdPhys);
      *reinterpret_cast<uint32_t *> (utrd + 20) = static_cast<uint32_t> (ucdPhys >> 32);
      *reinterpret_cast<uint32_t *> (utrd + 24) = (512U >> 2) | ((kRspOffset >> 2) << 16);
      *reinterpret_cast<uint32_t *> (utrd + 28) = (kPrdtOffset >> 2) << 16;
      ucd[0] = 0x01; ucd[1] = 0x00; ucd[2] = 0x00; ucd[3] = 0x01;
      cacheClean (gHost.virt, gHost.dmaBytes);
      __asm__ volatile ("dsb sy" ::: "memory");
      const uint32_t gen0 = hostCompletionCount (0);
      hostWrite (0x58, 1);                       // ring slot 0: last MMIO touch
      assert_wait_timeout ((event_t) (uintptr_t) &gSlotGen[0], THREAD_UNINT, 3000, NSEC_PER_MSEC);
      thread_block (THREAD_CONTINUE_NULL);
      const uint32_t gen1 = hostCompletionCount (0);
      panic ("NATIVE_UFS irqtest: gen %u->%u irqs=%u\\n"
             "utrd0=%08x ocs=%02x rsp=%02x %02x",
             gen0, gen1, gIrqCount,
             *reinterpret_cast<volatile uint32_t *> (utrd),
             *reinterpret_cast<volatile uint32_t *> (utrd + 8) & 0xff,
             ucd[kRspOffset + 6], ucd[kRspOffset + 7]);
    }
  }'''
assert old in t, 'queue anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-irqtest=1 added')
PY
grep -n 'irqtest' "$F" | head -3
echo "UFS_IRQTEST_PATCH_DONE"
