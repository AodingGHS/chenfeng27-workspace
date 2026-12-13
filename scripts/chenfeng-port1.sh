#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-port1.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
QEMU="$HOME/UniXNU-qemu"
MAIN="$HOME/UniXNU"

echo "== chenfeng defconfig before =="
cat "$DEV/configs/chenfeng_defconfig"
echo
echo "== copy the qemu bridge/stub recipes into the chenfeng device repo =="
mkdir -p "$DEV/scripts" "$DEV/package"
for s in build-link-stubs.py build-platform-power.py; do
  cp -f "$QEMU/scripts/$s" "$DEV/scripts/$s" && echo "copied $s"
done
for f in LinkStubs.c ShengPlatformPower.cpp; do
  cp -f "$QEMU/package/$f" "$DEV/package/$f" && echo "copied package/$f"
done
ls "$DEV/scripts" | head -10
ls "$DEV/package" | head -10
echo "CHENFENG_PORT1_DONE"
