#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/stage-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-stage"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-stage' in t:
    print('already patched')
    raise SystemExit(0)
anchor = '''  {
    unsigned ring = 0;
    PE_parse_boot_argn ("native-ufs-ring", &ring, sizeof (ring));'''
assert anchor in t, 'anchor'
block = '''  {
    unsigned stage = 0;
    PE_parse_boot_argn ("native-ufs-stage", &stage, sizeof (stage));
    if (stage) {
      // Bisect the first submit: 1 prepares the descriptor only, 2 also rings the doorbell, and both
      // stop before any polling.  Whichever stage shows text is the last one that completed.
      const UfsSlot slot = ufsSlot (0);
      hostClearUcd (slot);
      uint8_t *utrd = slot.utrd;
      uint32_t *words = reinterpret_cast<uint32_t *> (utrd);
      for (unsigned i = 0; i < 8; i++) words[i] = 0;
      words[0] = 0x10000000U;
      words[2] = 0x0fU;
      words[4] = static_cast<uint32_t> (slot.ucdPhys);
      words[5] = static_cast<uint32_t> (slot.ucdPhys >> 32);
      words[6] = (512U >> 2) | ((kRspOffset >> 2) << 16);
      words[7] = (kPrdtOffset >> 2) << 16;
      slot.ucd[3] = 1;
      cacheClean (utrd, 64);
      __asm__ volatile ("dsb sy" ::: "memory");
      if (stage == 1) {
        panic ("NATIVE_UFS stage1: descriptor prepared (no doorbell) utrd0=%08x ucd=%08x bus=%08x",
               words[0], static_cast<uint32_t> (slot.ucdPhys), read32 (gHost.hc, 0x50));
      }
      hostWrite (0x58, slot.bit);
      __asm__ volatile ("dsb sy" ::: "memory");
      panic ("NATIVE_UFS stage2: doorbell written bit=%x db=%08x",
             slot.bit, read32 (gHost.hc, 0x58));
    }
  }
'''
t = t.replace(anchor, block + anchor, 1)
p.write_text(t)
print('native-ufs-stage=1|2 added')
PY
grep -n 'native-ufs-stage' "$F" | head -2
echo "STAGE_PATCH_DONE"
