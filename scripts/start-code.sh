#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/start-code.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-startcode-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"
qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu cortex-a710 -m 1024 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot \
  -gdb tcp::1234 &
QPID=$!
sleep 40
cat > /tmp/gdb-startcode.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "PC = "
p/x $pc
printf "=== instructions leading to the halt ===\n"
x/50i $pc-0x130
printf "=== registers ===\n"
info registers x0 x1 x2 x3 x19 x20 x21 x22
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-startcode.cmd 2>&1 | tail -60
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "START_CODE_DONE $(date)"
