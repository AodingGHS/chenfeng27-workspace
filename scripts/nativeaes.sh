#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/nativeaes.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== where did build-arm-driver.py NativeAES put its objects? =="
find "$HOME/UniXNU/out/qemu/tree/build" -name "NativeAES.o" -o -name "original-bindings.o" 2>/dev/null | head
echo
echo "== the software-aes dir =="
ls -la "$HOME/UniXNU/out/qemu/tree/build/software-aes" 2>/dev/null || echo "missing"
echo
echo "== what does build-native-aes-bindings.py expect? =="
sed -n '1,45p' "$HOME/UniXNU/out/qemu/tree/scripts/build-native-aes-bindings.py"
echo "NATIVEAES_DONE"
