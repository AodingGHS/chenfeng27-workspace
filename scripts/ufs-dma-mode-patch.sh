#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-dma-mode-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers/NativeUfs"
cp -f "$D/NativeUfs.cpp" "$W/build-logs/NativeUfs.cpp.before-dmamode"
python3 - "$D/NativeUfs.cpp" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''  const unsigned counts[3] = { kRegionSlots, 8, 1 };
  for (unsigned attempt = 0; attempt < 3 && !gHost.virt; ++attempt) {'''
new = '''  const unsigned counts[3] = { kRegionSlots, 8, 1 };
  // Bring-up: the large physically contiguous request can block early in boot while the physical
  // pages are still fragmented and no pageout thread runs.  native-ufs-dma=1 starts at the
  // one-slot layout, =2 at eight slots; the default keeps the largest first.
  unsigned dmaMode = 0;
  PE_parse_boot_argn ("native-ufs-dma", &dmaMode, sizeof (dmaMode));
  const unsigned firstAttempt = dmaMode == 1 ? 2 : dmaMode == 2 ? 1 : 0;
  for (unsigned attempt = firstAttempt; attempt < 3 && !gHost.virt; ++attempt) {'''
assert old in t, 'dma loop anchor'
p.write_text(t.replace(old, new, 1))
print('added native-ufs-dma=1/2 to start from the smaller layouts')
PY
grep -n 'firstAttempt' "$D/NativeUfs.cpp" | head -3
echo "UFS_DMA_MODE_PATCH_DONE"
