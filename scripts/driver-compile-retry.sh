#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/driver-compile-retry.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$T" || exit 1
for i in 1 2 3; do
  echo "=== attempt $i $(date +%H:%M:%S) ==="
  python3 "$T/scripts/build-arm-driver.py" NativeUfs > "/tmp/att$i.log" 2>&1
  rc=$?
  echo "rc=$rc"
  if [ $rc -eq 0 ]; then
    ls -l "$T/build/native-ufs/libNativeUfs.a"
    break
  fi
  grep -m1 'Stack dump\|crash\|assert' "/tmp/att$i.log" || true
done
echo "DRIVER_COMPILE_RETRY_DONE"
