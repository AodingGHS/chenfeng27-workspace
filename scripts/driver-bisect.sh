#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/driver-bisect.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
try () {
  local label="$1" src="$2"
  rm -rf "$T/drivers/NativeUfs"
  cp -a "$HOME/chenfeng-local/drivers/NativeUfs" "$T/drivers/NativeUfs"
  cp -f "$src" "$T/drivers/NativeUfs/NativeUfs.cpp"
  python3 "$T/scripts/build-arm-driver.py" NativeUfs > "/tmp/bisect-$label.log" 2>&1
  echo "$label rc=$?"
}
echo "=== A: current file ==="
try current "$HOME/chenfeng-local/drivers/NativeUfs/NativeUfs.cpp"
echo "=== B: pre-uic file ==="
try preuic "$W/build-logs/NativeUfs.cpp.before-uic"
echo "=== C: pre-round2 (before F1/F2) ==="
try preround2 "$W/build-logs/NativeUfs.cpp.before-round2"
echo "DRIVER_BISECT_DONE"
