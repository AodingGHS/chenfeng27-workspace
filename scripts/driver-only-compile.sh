#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/driver-only-compile.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
[ -d "$T" ] || { echo "tree missing"; exit 1; }
echo "=== copy the local driver into the tree ==="
rm -rf "$T/drivers/NativeUfs"
cp -a "$HOME/chenfeng-local/drivers/NativeUfs" "$T/drivers/NativeUfs"
echo "=== compile the driver archive only ==="
cd "$T" || exit 1
bash scripts/build-native-ufs.sh 2>&1 | tail -25
echo "rc=$?"
ls -l "$T/build/sheng-ufs/libShengUfs.a" 2>/dev/null
echo "DRIVER_ONLY_COMPILE_DONE"
