#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/upstream-compile.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
rm -rf "$T/drivers/NativeUfs"
cp -a "$HOME/chenfeng-local/drivers/NativeUfs" "$T/drivers/NativeUfs"
cp -f "$HOME/chenfeng-local/drivers/ShengUfs-src/NativeUfs.cpp" "$T/drivers/NativeUfs/NativeUfs.cpp"
python3 "$T/scripts/build-arm-driver.py" NativeUfs > /tmp/upstream.log 2>&1
echo "upstream rc=$?"
tail -3 /tmp/upstream.log
echo "UPSTREAM_COMPILE_DONE"
