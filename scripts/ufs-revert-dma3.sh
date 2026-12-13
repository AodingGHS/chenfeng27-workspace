#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-revert-dma3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers/NativeUfs"
if [ -f "$W/build-logs/NativeUfs.cpp.before-dma3" ]; then
  cp -f "$W/build-logs/NativeUfs.cpp.before-dma3" "$D/NativeUfs.cpp"
  echo "restored the dma=1 + trace source"
else
  echo "backup missing"
fi
echo "=== dma modes in the restored source ==="
grep -n 'native-ufs-dma\|firstAttempt\|hostTrace (' "$D/NativeUfs.cpp" | head -8
echo "=== no pmap include ==="
grep -c 'arm/pmap/pmap.h\|pmap_find_phys\|kvtophys' "$D/NativeUfs.cpp" || true
echo "UFS_REVERT_DMA3_DONE"
