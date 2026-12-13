#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-lowdma-patch.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
cp -f "$F" "$W/build-logs/NativeUfs.cpp.before-lowdma"
python3 - "$F" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()
old = '''  const bool wide = read32 (gHost.hc, 0) & 0x01000000;'''
new = '''  unsigned lowDma = 0;
  PE_parse_boot_argn ("native-ufs-low-dma", &lowDma, sizeof (lowDma));
  // native-ufs-low-dma forces the request-list/DMA region below 4 GiB even when the controller
  // advertises 64-bit addressing: the first UTP command hangs when its descriptors live above it.
  const bool wide = lowDma ? false : (read32 (gHost.hc, 0) & 0x01000000) != 0;'''
assert old in t, 'wide'
p.write_text(t.replace(old, new, 1))
print('native-ufs-low-dma=1 added')
PY
grep -n 'native-ufs-low-dma\|const bool wide' "$F" | head -4
echo "UFS_LOWDMA_PATCH_DONE"
