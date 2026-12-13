#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gdb-step.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-gdb-serial2.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

qemu-system-aarch64 \
  -M virt -cpu cortex-a72 -m 1024 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot \
  -S -gdb tcp::1234 &
QPID=$!
sleep 2

cat > /tmp/gdb2.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
hbreak *0x4b810488
continue
printf "=== at kernel entry ===\n"
info registers pc sp x0
x/4i $pc
hbreak *0x4b81205c
continue
printf "=== after the entry branch (trampoline) ===\n"
info registers pc sp
x/8i $pc
stepi
stepi
stepi
stepi
stepi
printf "=== after 5 single steps ===\n"
info registers pc sp x0 x1
x/6i $pc
GDB
timeout 180 gdb-multiarch -q -batch -x /tmp/gdb2.cmd 2>&1 | tail -50
echo "gdb rc=$?"
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "GDB_STEP_DONE $(date)"
