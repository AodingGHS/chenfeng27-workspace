#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-tm-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-tm"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-tm' in t:
    print('already patched')
    raise SystemExit(0)
old = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;
  {'''
new = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;
  {
    unsigned tm = 0;
    PE_parse_boot_argn ("native-ufs-tm", &tm, sizeof (tm));
    if (tm) {
      // Linux's ufshcd_make_hba_operational() publishes the task-management list before the first
      // doorbell; this driver never did.  A 1 KiB zeroed block out of region A's free gap serves as it.
      constexpr uint32_t kTmOffset = 6144;
      const uint64_t base = (gUtrlPhys ? gUtrlPhys : gHost.phys) + kTmOffset;
      uint8_t *tmr = gHost.virt + kTmOffset;
      for (unsigned i = 0; i < 1024; i++) tmr[i] = 0;
      cacheClean (tmr, 1024);
      __asm__ volatile ("dsb sy" ::: "memory");
      hostWrite (0x70, static_cast<uint32_t> (base));
      hostWrite (0x74, static_cast<uint32_t> (base >> 32));
      hostWrite (0x80, 1);                       // UTMRLRSR = 1
      IODelay (200);
      unsigned tmrsr = read32 (gHost.hc, 0x80) & 1U;
      if (tm == 2) {
        panic ("NATIVE_UFS tm: base=%llx utmrba=%08x %08x utmrlrsr=%u hcs=%08x",
               base, read32 (gHost.hc, 0x70), read32 (gHost.hc, 0x74), tmrsr,
               read32 (gHost.hc, 0x30));
      }
    }
  }
  {'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-tm=1|2 added')
PY
grep -n 'native-ufs-tm\|0x80, 1' "$F" | head -4
echo "UFS_TM_PATCH_DONE"
