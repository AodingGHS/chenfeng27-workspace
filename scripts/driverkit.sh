#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/driverkit.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree"
echo "== DRIVERKIT knobs in the build script =="
grep -n "DRIVERKIT\|DriverKit\|driverkit" "$T/scripts/build-xnu-4k-baseline.sh" | head -20
echo
echo "== the guard around IOUserServer.cpp in makedefs =="
grep -rn "IOUserServer\|DriverKit" "$T/.cache/xnu-work/makedefs/" 2>/dev/null | head -10
echo
echo "== is IOUserServer.o in the object list? =="
find "$T/build/xnu/ios-obj" -name "IOUserServer*.o" 2>/dev/null | head -5
grep -c "IOUserServer" "$T/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/iokit/conf/filelist" 2>/dev/null || true
echo
echo "== prelink plan: what it needs =="
grep -n "def unique_kernel_binding" -A20 "$HOME/UniXNU/kits/XnuPrelink/native_prelink.py" | head -30
echo "DRIVERKIT_DONE"
