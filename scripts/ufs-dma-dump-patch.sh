#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-dma-dump-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-dmadump"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'native-ufs-dma-dump' in t:
    print('already patched')
    raise SystemExit(0)
old = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;'''
new = '''  hostSlotsUpgrade (regionSlots, entries, wide);
  if (!hostStartQueue (why)) return false;
  {
    unsigned dmadump = 0;
    PE_parse_boot_argn ("native-ufs-dma-dump", &dmadump, sizeof (dmadump));
    if (dmadump) {
      const uint64_t segment = gHost.phys;
      const uint64_t vtophys = ml_vtophys (reinterpret_cast<vm_offset_t> (gHost.virt));
      const uint64_t utrlba = (uint64_t (read32 (gHost.hc, 0x54)) << 32) | read32 (gHost.hc, 0x50);
      panic ("NATIVE_UFS dma dump\\n"
             "segment=%llx vtophys=%llx bytes=%x wide=%u\\n"
             "utrlba=%llx virt=%p",
             segment, vtophys, gHost.dmaBytes, wide ? 1U : 0U, utrlba,
             static_cast<void *> (gHost.virt));
    }
  }'''
assert old in t, 'anchor'
p.write_text(t.replace(old, new, 1))
print('native-ufs-dma-dump=1 added')
PY
grep -n 'dma dump' "$F" | head -2
echo "UFS_DMA_DUMP_PATCH_DONE"
