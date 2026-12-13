#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-fix1.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== qemu repo scripts =="
ls "$HOME/UniXNU-qemu/scripts" | head -40
echo
echo "== which archives does its board.toml ask for =="
sed -n '/^archives = \[/,/^\]/p' "$HOME/UniXNU-qemu/board.toml"
echo
echo "== are those scripts present? =="
for s in build-corecrypto-14.py build-arm-driver.py build-native-aes-bindings.py build-libpthread-kernel.py build-mockfs-fixture.py build-link-stubs.py build-platform-power.py; do
  if [ -f "$HOME/UniXNU-qemu/scripts/$s" ]; then echo "device repo: $s"; elif [ -f "$HOME/UniXNU/scripts/$s" ]; then echo "main repo  : $s"; else echo "MISSING    : $s"; fi
done
echo
echo "== what does the assembled tree contain? =="
ls "$HOME/UniXNU/out/qemu/tree/scripts" | grep -E "mockfs|platform-power|link-stubs|native-aes" || echo "none of them"
echo "QEMU_FIX1_DONE"
