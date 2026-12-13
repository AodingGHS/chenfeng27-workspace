#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/info-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-info"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-info' in t:
    print('already patched')
    raise SystemExit(0)
anchor = '''  PE_parse_boot_argn ("native-ufs-adopt", &adoptArg, sizeof (adoptArg));'''
# place the info probe after the slot geometry override, i.e. before the queue section
marker = '''  hostSlotsInit (regionSlots, gHost.lock);'''
assert marker in t, 'slots init anchor'
block = '''  hostSlotsInit (regionSlots, gHost.lock);
  {
    unsigned info = 0;
    PE_parse_boot_argn ("native-ufs-info", &info, sizeof (info));
    if (info) {
      const UfsSlot slot = ufsSlot (0);
      panic ("NATIVE_UFS info\\n"
             "hc=%p virt=%p phys=%llx dmaBytes=%x listmode=%u uncached=%u\\n"
             "slot0 utrd=%p ucd=%p ucdPhys=%llx data=%p dataPhys=%llx entry=%u bit=%x\\n"
             "ucd[0..3]=%02x %02x %02x %02x utrd0=%08x",
             reinterpret_cast<void *> (gHost.hc), static_cast<void *> (gHost.virt), gHost.phys,
             gHost.dmaBytes, native_ufs_list_mode, gListUncached ? 1U : 0U,
             static_cast<void *> (slot.utrd), static_cast<void *> (slot.ucd), slot.ucdPhys,
             static_cast<void *> (slot.data), slot.dataPhys, slot.entry, slot.bit,
             slot.ucd ? slot.ucd[0] : 0, slot.ucd ? slot.ucd[1] : 0,
             slot.ucd ? slot.ucd[2] : 0, slot.ucd ? slot.ucd[3] : 0,
             slot.utrd ? *reinterpret_cast<uint32_t *> (slot.utrd) : 0);
    }
  }'''
t = t.replace(marker, block, 1)
p.write_text(t)
print('native-ufs-info=1 added')
PY
grep -n 'native-ufs-info' "$F" | head -2
echo "INFO_PATCH_DONE"
