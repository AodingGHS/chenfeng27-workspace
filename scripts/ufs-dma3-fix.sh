#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-dma3-fix.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers/NativeUfs"
python3 - "$D/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
# kvtophys lives in the arm pmap header, not the generic one
t = t.replace('#include <vm/pmap.h>', '#include <arm/pmap/pmap.h>', 1)
old = '''      ppnum_t pn = pmap_find_phys (kernel_pmap, kva);
      if (pn) {
        gHost.virt = reinterpret_cast<uint8_t *> (kva);
        gHost.phys = static_cast<uint64_t> (pn) << 12;'''
new = '''      pmap_paddr_t pa = kvtophys (kva);
      if (pa) {
        gHost.virt = reinterpret_cast<uint8_t *> (kva);
        gHost.phys = static_cast<uint64_t> (pa);'''
assert old in t, 'pmap_find_phys block'
p.write_text(t.replace(old, new, 1))
print('switched to kvtophys')
PY
grep -n 'kvtophys\|arm/pmap/pmap.h' "$D/NativeUfs.cpp" | head -4
echo "UFS_DMA3_FIX_DONE"
