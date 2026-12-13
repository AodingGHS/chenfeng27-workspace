#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-smmu-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$W/build-logs/run/stock.dtb"
[ -s "$D" ] || { echo "no dtb"; exit 1; }
echo "=== apps_smmu node ==="
for n in $(fdtget -l "$D" /soc 2>/dev/null | grep -i 'smmu' | head -3); do
  echo "--- /soc/$n ---"
  fdtget -t s "$D" "/soc/$n" compatible 2>/dev/null
  fdtget -t x "$D" "/soc/$n" reg 2>/dev/null
  fdtget -t x "$D" "/soc/$n" '#iommu-cells' 2>/dev/null
done
echo
echo "=== ufshc: iommus / interconnects / power-domains ==="
for p in iommus interconnects power-domains required-opps; do
  v=$(fdtget -t x "$D" /soc/ufshc@1d84000 "$p" 2>/dev/null) && echo "  $p = $v"
done
echo
echo "=== driver's expectations ==="
grep -nE 'NATIVE_UFS_STREAM|UFS_APPS_SMMU_BASE|UFS_APPS_SMMU_SIZE' "$HOME/chenfeng-local/drivers/NativeUfs/GccUfs.h" | head -6
echo "UFS_SMMU_CHECK_DONE"
