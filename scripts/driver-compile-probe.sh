#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/driver-compile-probe.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$T" || exit 1
echo "=== sync the local driver into the tree ==="
rm -rf "$T/drivers/NativeUfs"
cp -a "$HOME/chenfeng-local/drivers/NativeUfs" "$T/drivers/NativeUfs"
echo
echo "=== step 1: build-arm-driver.py NativeUfs ==="
python3 "$T/scripts/build-arm-driver.py" NativeUfs > /tmp/step1.log 2>&1
echo "step1 rc=$?"
tail -3 /tmp/step1.log
ls -l "$T/build/native-ufs/libNativeUfs.a" 2>/dev/null
echo
echo "=== step 2: the wrapper ==="
bash "$T/scripts/build-native-ufs.sh" > /tmp/step2.log 2>&1
echo "step2 rc=$?"
grep -c 'compiled' /tmp/step2.log
tail -3 /tmp/step2.log
ls -l "$T/build/sheng-ufs/libShengUfs.a" 2>/dev/null
echo "DRIVER_COMPILE_PROBE_DONE"
