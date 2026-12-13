#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-fwfmt-modes.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-modes"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# mode 2: submit, sleep, report without touching controller MMIO at all
# mode 3: submit, then poll the UTRD's OCS field in memory (never the controller)
old = '''  cacheClean (virt, 16384);
  __asm__ volatile ("dsb sy" ::: "memory");
  write32 (hc, 0x20, 0xffffffffU);
  write32 (hc, 0x58, 1);
  uint32_t polls = 0;
  for (;;) {
    const uint32_t is = read32 (hc, 0x20);
    const uint32_t db = read32 (hc, 0x58);
    if (!(db & 1) || (is & 1)) break;
    if (++polls > 400000U) break;
    IODelay (1);
  }
  cacheCivac (virt, 16384);'''
new = '''  cacheClean (virt, 16384);
  __asm__ volatile ("dsb sy" ::: "memory");
  unsigned mode = 1;
  PE_parse_boot_argn ("native-ufs-fwfmt", &mode, sizeof (mode));
  if (mode == 2) {
    // Submit only. No controller MMIO read afterwards: this tells whether the doorbell write
    // itself stalls or whether the following status read does.
    IOSleep (2000);
    panic ("NATIVE_UFS fwfmt 2: submitted, slept, no MMIO read afterward (utrd0=%08x ocs=%02x)",
           *reinterpret_cast<volatile uint32_t *> (utrd), *reinterpret_cast<volatile uint32_t *> (utrd + 8) & 0xff);
  }
  uint32_t polls = 0;
  if (mode == 3) {
    // Poll the descriptor's own OCS field in memory; the controller MMIO is never read again.
    for (;;) {
      cacheClean (virt, 16384);
      __asm__ volatile ("dsb sy" ::: "memory");
      const uint32_t ocs = *reinterpret_cast<volatile uint32_t *> (utrd + 8) & 0xffU;
      if (ocs != 0x0fU || ++polls > 400000U) break;
      IODelay (1);
    }
    panic ("NATIVE_UFS fwfmt 3: memory-OCS poll\\n"
           "polls=%u utrd0=%08x ocs=%02x rsp=%02x %02x tag=%02x",
           polls, *reinterpret_cast<volatile uint32_t *> (utrd),
           *reinterpret_cast<volatile uint32_t *> (utrd + 8) & 0xff,
           ucd[32 + 6], ucd[32 + 7], ucd[32 + 3]);
  }
  write32 (hc, 0x20, 0xffffffffU);
  write32 (hc, 0x58, 1);
  for (;;) {
    const uint32_t is = read32 (hc, 0x20);
    const uint32_t db = read32 (hc, 0x58);
    if (!(db & 1) || (is & 1)) break;
    if (++polls > 400000U) break;
    IODelay (1);
  }
  cacheClean (virt, 16384);'''
assert old in t, 'fwfmt body'
p.write_text(t.replace(old, new, 1))
print('fwfmt modes 2 (no MMIO after submit) and 3 (memory-OCS polling) added')
PY
grep -n 'fwfmt 2\|fwfmt 3' "$F" | head -4
echo "UFS_FWFMT_MODES_DONE"
