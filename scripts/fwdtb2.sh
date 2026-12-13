#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/fwdtb2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

dtc -I dtb -O dts -f /tmp/fw0.dtb > /tmp/fw0.dts 2>/tmp/dtc.err
echo "dtc rc=$? ; dts lines $(wc -l < /tmp/fw0.dts)"
head -3 /tmp/dtc.err

echo "== model =="
grep -m 4 "^	model\|model = " /tmp/fw0.dts | head -4
echo "== root compatible =="
grep -m 2 -A3 "compatible = " /tmp/fw0.dts | head -8
echo "== memory nodes =="
grep -n -A4 "memory@" /tmp/fw0.dts | head -20
echo "== chosen =="
grep -n -A10 "chosen {" /tmp/fw0.dts | head -16
echo "== panel hint =="
grep -m 6 -E "qcom,mdss_dsi.*n9|panel.*n9|synaptics" /tmp/fw0.dts | head -6
echo "FWDTB2_DONE"
