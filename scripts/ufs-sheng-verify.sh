#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-sheng-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== SM8550 driver constants vs the device DT ==="
grep -nE 'UFS_HC_BASE|UFS_PHY_BASE|GCC_BASE|NATIVE_UFS_STREAM|GCC_UFS_PHY_(GDSCR|AXI_ENABLE|AHB_ENABLE)' \
  "$HOME/chenfeng-local/drivers/NativeUfs/GccUfs.h" | head -10
echo
echo "=== device DT (stock.dtb) ==="
D="$W/build-logs/run/stock.dtb"
[ -s "$D" ] && for n in ufshc@1d84000 ufsphy_mem@1d80000; do
  echo "--- /soc/$n ---"
  fdtget -t x "$D" "/soc/$n" reg 2>/dev/null
done
echo
echo "=== kernel ==="
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
sha256sum "$K" 2>/dev/null | cut -c1-24
echo "NativeUfs strings: $(strings "$K" 2>/dev/null | grep -c NativeUfs)"
echo "sm8550-ufshc strings: $(strings "$K" 2>/dev/null | grep -c 'qcom,sm8550-ufshc')"
echo "qcom,ufshc strings: $(strings "$K" 2>/dev/null | grep -c 'qcom,ufshc')"
echo
echo "=== test image ==="
ls -l "$W/out/vendor_boot-chenfeng-ipad-ufsprobe10.img" 2>/dev/null
sha256sum "$W/out/vendor_boot-chenfeng-ipad-ufsprobe10.img" 2>/dev/null | cut -c1-24
echo "UFS_SHENG_VERIFY_DONE"
