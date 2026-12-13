#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/dma-bias-complete.log"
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

# 1) a single global bias, applied wherever a buffer address leaves the kernel for the controller.
old = 'static uint64_t gDmaLimit = 1ULL << 48;'
if old not in t:
    old = 'static uint32_t gSpinUs'
assert old in t, 'anchor for the global'
t = t.replace(old, 'static uint64_t gDmaBias = 0;   // kernel physical = device address + DRAM base on this board\n' + old, 1)
applied.append('global')

# 2) hostContiguous: validate against the kernel address, then hand the caller the device address.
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
assert old in t, 'hostContiguous anchor'
t = t.replace(old, new, 1); applied.append('hostContiguous')

# 3) hostDmaAddress (zero-copy path).
old = '''  const uint64_t address = ml_vtophys (reinterpret_cast<vm_offset_t> (va));
  return address && address < gDmaLimit && gDmaLimit - address >= 4096 ? address : 0;'''
new = '''  uint64_t address = ml_vtophys (reinterpret_cast<vm_offset_t> (va));
  if (!address || address >= gDmaLimit || gDmaLimit - address < 4096) return 0;
  if (gDmaBias && address > gDmaBias) address -= gDmaBias;
  return address;'''
assert old in t, 'hostDmaAddress anchor'
t = t.replace(old, new, 1); applied.append('hostDmaAddress')

# 4) remember the bias where it is parsed.
old = '''      phys = phys - dmaBias;
    }'''
new = '''      phys = phys - dmaBias;
      gDmaBias = dmaBias;
    }'''
assert old in t, 'bias anchor'
t = t.replace(old, new, 1); applied.append('bias stored')

p.write_text(t)
print('applied:', ', '.join(applied))
PY
grep -n 'gDmaBias' "$F" | head -6
echo "DMA_BIAS_COMPLETE_DONE"
