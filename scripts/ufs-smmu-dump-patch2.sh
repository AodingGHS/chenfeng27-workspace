#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-smmu-dump-patch2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-smmu-dump' in t:
    print('already patched')
    raise SystemExit(0)
old = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;'''
new = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;
  {
    unsigned dump = 0;
    PE_parse_boot_argn ("native-ufs-smmu-dump", &dump, sizeof (dump));
    if (dump) {
      const uint32_t idr0 = gHost.smmu ? read32 (gHost.smmu, 0x20) : 0;
      const uint32_t idr1 = gHost.smmu ? read32 (gHost.smmu, 0x24) : 0;
      uint32_t smr[4] = { 0, 0, 0, 0 }, s2cr[4] = { 0, 0, 0, 0 };
      uint32_t sctlr1 = 0, cbar1 = 0;
      for (unsigned i = 0; i < 4; i++) {
        smr[i] = gHost.smmu ? read32 (gHost.smmu, 0x800 + 4 * i) : 0;
        s2cr[i] = gHost.smmu ? read32 (gHost.smmu, 0xc00 + 4 * i) : 0;
      }
      if (gHost.smmu) {
        const unsigned pages = 1U << (((idr1 >> 28) & 7) + 1);
        sctlr1 = read32 (gHost.smmu + (pages + 1) * 4096);
        cbar1 = read32 (gHost.smmu + 0x1000 + 4);
      }
      panic ("NATIVE_UFS smmu dump\\n"
             "smmu=%p idr0=%08x idr1=%08x\\n"
             "smr %08x %08x %08x %08x\\n"
             "s2cr %08x %08x %08x %08x\\n"
             "cb1 sctlr=%08x cbar=%08x\\n"
             "hc is=%08x hcs=%08x hce=%08x ba=%08x %08x db=%08x",
             (void *) gHost.smmu, idr0, idr1,
             smr[0], smr[1], smr[2], smr[3],
             s2cr[0], s2cr[1], s2cr[2], s2cr[3],
             sctlr1, cbar1,
             read32 (gHost.hc, 0x20), read32 (gHost.hc, 0x30), read32 (gHost.hc, 0x34),
             read32 (gHost.hc, 0x50), read32 (gHost.hc, 0x54), read32 (gHost.hc, 0x58));
    }
  }'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-smmu-dump=1 added')
PY
grep -n 'smmu dump' "$F" | head -2
echo "UFS_SMMU_DUMP2_DONE"
