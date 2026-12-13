#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-driver-props.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers/ArmCpu"
echo "=== files ==="
ls "$D"
echo
echo "=== property lookups in the native ArmCpu driver ==="
grep -rn "cpu-id\|cluster-id\|l2-cache-id\|l3-cache-id\|cluster-type\|die-cluster\|cluster-core-id\|arm-processor\|timebase" "$D" 2>/dev/null | head -30
echo
echo "=== what the driver reads from the DT ==="
grep -rn "getProperty\|Property\|IODTGet\|searchProperty" "$D"/*.cpp "$D"/*.h 2>/dev/null | head -30
echo "ARMCPU_DRIVER_PROPS_DONE"
