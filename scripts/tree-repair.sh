#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/tree-repair.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
L="$HOME/chenfeng-local/drivers/NativeUfs"
echo "=== 1. link the local driver into the tree ==="
rm -rf "$T/drivers/NativeUfs"
ln -s "$L" "$T/drivers/NativeUfs"
ls -ld "$T/drivers/NativeUfs"
ls "$T/drivers/NativeUfs/NativeUfs.cpp"
echo
echo "=== 2. refresh the two build recipes ==="
cp -f "$HOME/UniXNU/scripts/build-arm-driver.py" "$T/scripts/build-arm-driver.py"
cp -f "$HOME/UniXNU/scripts/build-native-ufs.sh" "$T/scripts/build-native-ufs.sh"
grep -c 'meta_features' "$T/scripts/build-arm-driver.py"
echo
echo "=== 3. compile the driver ==="
cd "$T" || exit 1
python3 scripts/build-arm-driver.py NativeUfs > /tmp/tree1.log 2>&1
echo "step1 rc=$?"
tail -3 /tmp/tree1.log
ls -l "$T/build/native-ufs/libNativeUfs.a" 2>/dev/null
echo "TREE_REPAIR_DONE"
