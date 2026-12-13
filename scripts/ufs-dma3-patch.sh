#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-dma3-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers/NativeUfs"
cp -f "$D/NativeUfs.cpp" "$W/build-logs/NativeUfs.cpp.before-dma3"
python3 - "$D/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

# include pmap for pmap_find_phys
if '#include <vm/pmap.h>' not in t:
    t = t.replace('#include <vm/vm_kern.h>', '#include <vm/vm_kern.h>\n#include <vm/pmap.h>', 1)

old = '''  const unsigned firstAttempt = dmaMode == 1 ? 2 : dmaMode == 2 ? 1 : 0;
  for (unsigned attempt = firstAttempt; attempt < 3 && !gHost.virt; ++attempt) {'''
new = '''  const unsigned firstAttempt = dmaMode == 1 ? 2 : dmaMode == 2 ? 1 : 0;
  if (dmaMode == 3) {
    // Bring-up: a contiguous kernel mapping that never waits for pages.  The regular
    // IOBufferMemoryDescriptor path can block while no pageout thread runs yet, so this
    // variant fails fast instead (and the caller reports it).
    vm_offset_t kva = 0;
    if (kmem_alloc_contig (kernel_map, &kva, uint32_t (kDmaBytes), PAGE_MASK, 0, 0,
                           KMA_NOPAGEWAIT, VM_KERN_MEMORY_BSD) == KERN_SUCCESS) {
      ppnum_t pn = pmap_find_phys (kernel_pmap, kva);
      if (pn) {
        gHost.virt = reinterpret_cast<uint8_t *> (kva);
        gHost.phys = static_cast<uint64_t> (pn) << 12;
        gHost.dmaBytes = uint32_t (kDmaBytes);
        gHost.lock = IOLockAlloc ();
        bzero (gHost.virt, gHost.dmaBytes);
        cacheCivac (gHost.virt, gHost.dmaBytes);
      }
    }
  }
  for (unsigned attempt = firstAttempt; attempt < 3 && !gHost.virt; ++attempt) {'''
assert old in t, 'dma loop anchor'
p.write_text(t.replace(old, new, 1))
print('added native-ufs-dma=3 (KMA_NOPAGEWAIT contiguous mapping)')
PY
grep -n 'dmaMode == 3' "$D/NativeUfs.cpp" | head -3
echo "UFS_DMA3_PATCH_DONE"
