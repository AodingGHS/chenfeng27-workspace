#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-inventory.log"
RUN="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$RUN/stock.dtb"
[ -s "$D" ] || { echo "no dtb"; exit 1; }

echo "=== /soc children mentioning ufs ==="
fdtget -l "$D" /soc 2>/dev/null | grep -i "ufs" || echo "  (none by name)"
echo
for n in $(fdtget -l "$D" /soc 2>/dev/null | grep -i "ufs"); do
  echo "=== /soc/$n ==="
  for p in compatible reg interrupts interrupt-names clocks clock-names power-domains iommus resets reset-names phy-names status; do
    v=$(fdtget -t x "$D" "/soc/$n" "$p" 2>/dev/null) && echo "  $p = $v"
  done
  sv=$(fdtget -t s "$D" "/soc/$n" compatible 2>/dev/null) && echo "  compatible(str) = $sv"
done
echo
echo "=== gcc / clock controller ==="
for n in $(fdtget -l "$D" /soc 2>/dev/null | grep -i "gcc\|clock-controller" | head -4); do
  echo "=== /soc/$n ==="
  fdtget -t s "$D" "/soc/$n" compatible 2>/dev/null
  fdtget -t x "$D" "/soc/$n" reg 2>/dev/null
done
echo
echo "=== interrupts parent ==="
fdtget -t s "$D" /soc interrupt-parent 2>/dev/null || true
echo "UFS_INVENTORY_DONE"
