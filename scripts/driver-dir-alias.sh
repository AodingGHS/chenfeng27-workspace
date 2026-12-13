#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/driver-dir-alias.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
D="$HOME/chenfeng-local/drivers"
echo "=== alias ShenUfs -> NativeUfs (the component id vs the local directory name) ==="
ln -sfn NativeUfs "$D/ShengUfs"
ls -ld "$D/ShengUfs" "$D/NativeUfs"
ls "$D/ShengUfs/NativeUfs.cpp"
echo
T="$HOME/UniXNU/out/chenfeng/tree"
echo "=== link it into the tree under both names ==="
rm -rf "$T/drivers/NativeUfs" "$T/drivers/ShengUfs"
ln -s "$D/NativeUfs" "$T/drivers/NativeUfs"
ln -s "$D/ShengUfs" "$T/drivers/ShengUfs"
ls -ld "$T/drivers/ShengUfs"
echo
echo "=== compile ==="
cd "$T" || exit 1
python3 scripts/build-arm-driver.py NativeUfs > /tmp/alias1.log 2>&1
echo "step1 rc=$?"
tail -3 /tmp/alias1.log
ls -l "$T/build/native-ufs/"*.a 2>/dev/null
echo "DRIVER_DIR_ALIAS_DONE"
