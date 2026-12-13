#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/frame-walk2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
PANIC=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_panic"{print "0x"$1; exit}')

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-frame2-serial.log"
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

cat > /tmp/gdb-frames2.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *$PANIC
continue
printf "=== panic hit ===\n"
p/x \$lr
set \$f = \$x29
printf "frame0 lr: "
p/x *(unsigned long long *)(\$f + 8)
set \$f = *(unsigned long long *)\$f
printf "frame1 lr: "
p/x *(unsigned long long *)(\$f + 8)
set \$f = *(unsigned long long *)\$f
printf "frame2 lr: "
p/x *(unsigned long long *)(\$f + 8)
set \$f = *(unsigned long long *)\$f
printf "frame3 lr: "
p/x *(unsigned long long *)(\$f + 8)
set \$f = *(unsigned long long *)\$f
printf "frame4 lr: "
p/x *(unsigned long long *)(\$f + 8)
GDB
timeout 150 gdb-multiarch -q -batch -x /tmp/gdb-frames2.cmd 2>&1 | tail -30
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "FRAME_WALK2_DONE $(date)"
