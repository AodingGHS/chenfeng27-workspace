#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/driver-compile-probe2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
echo "=== sync the patched scripts into the tree ==="
cp -f "$HOME/UniXNU/scripts/build-arm-driver.py" "$T/scripts/build-arm-driver.py"
cp -f "$HOME/UniXNU/scripts/build-native-ufs.sh" "$T/scripts/build-native-ufs.sh"
grep -n 'meta_features' "$T/scripts/build-arm-driver.py" | head -2
echo
echo "=== compile the driver ==="
rm -rf "$T/drivers/NativeUfs"
cp -a "$HOME/chenfeng-local/drivers/NativeUfs" "$T/drivers/NativeUfs"
python3 "$T/scripts/build-arm-driver.py" NativeUfs > /tmp/dc1.log 2>&1
echo "step1 rc=$?"
tail -3 /tmp/dc1.log
ls -l "$T/build/native-ufs/libNativeUfs.a" 2>/dev/null
echo
bash "$T/scripts/build-native-ufs.sh" > /tmp/dc2.log 2>&1
echo "step2 rc=$?"
grep -c 'compiled' /tmp/dc2.log
ls -l "$T/build/sheng-ufs/libShengUfs.a" 2>/dev/null
echo "DRIVER_COMPILE_PROBE2_DONE"
