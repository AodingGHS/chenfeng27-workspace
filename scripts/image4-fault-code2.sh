#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/image4-fault-code2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-i4f2-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"
qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu cortex-a710 -m 2048 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot \
  -gdb tcp::1234 &
QPID=$!
sleep 35
cat > /tmp/gdb-i4f2.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
p/x $pc
x/20i 0xfffffff004a927e0
info registers x0 x1 x8 x9 x19 x20
p/x $ESR_EL1
p/x $FAR_EL1
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-i4f2.cmd 2>&1 | tail -40
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "IMAGE4_FAULT_CODE2_DONE $(date)"
