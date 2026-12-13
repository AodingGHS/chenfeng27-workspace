#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/dma-bias-complete2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-bias2"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'gDmaBias' in t:
    print('already patched')
    raise SystemExit(0)
applied = []

old = 'static uint64_t gDmaLimit = 0;'
assert old in t
t = t.replace(old, 'static uint64_t gDmaBias = 0;   // kernel physical = device address + DRAM base on this board\n' + old, 1)
applied.append('global')

old = '''  *phys = dma->getPhysicalSegment (0, &contiguous, kIOMemoryMapperNone);
  if (!*virt || !*phys || (*phys & 4095) || contiguous < bytes || !hostReachable (*phys, bytes, wide)) {
    dma->release ();
    return nullptr;
  }'''
new = '''  *phys = dma->getPhysicalSegment (0, &contiguous, kIOMemoryMapperNone);
  if (!*virt || !*phys || (*phys & 4095) || contiguous < bytes || !hostReachable (*phys, bytes, wide)) {
    dma->release ();
    return nullptr;
  }
  if (gDmaBias && *phys > gDmaBias) *phys -= gDmaBias;   // the controller sees device addresses'''
assert old in t, 'hostContiguous'
t = t.replace(old, new, 1); applied.append('hostContiguous')

old = '''  const uint64_t address = ml_vtophys (reinterpret_cast<vm_offset_t> (va));
  return address && address < gDmaLimit && gDmaLimit - address >= 4096 ? address : 0;'''
new = '''  uint64_t address = ml_vtophys (reinterpret_cast<vm_offset_t> (va));
  if (!address || address >= gDmaLimit || gDmaLimit - address < 4096) return 0;
  if (gDmaBias && address > gDmaBias) address -= gDmaBias;
  return address;'''
assert old in t, 'hostDmaAddress'
t = t.replace(old, new, 1); applied.append('hostDmaAddress')

old = '''      phys = phys - dmaBias;
    }'''
new = '''      phys = phys - dmaBias;
      gDmaBias = dmaBias;
    }'''
assert old in t, 'bias store'
t = t.replace(old, new, 1); applied.append('bias stored')
p.write_text(t)
print('applied:', ', '.join(applied))
PY
grep -n 'gDmaBias' "$F" | head -6
echo "DMA_BIAS_COMPLETE2_DONE"
