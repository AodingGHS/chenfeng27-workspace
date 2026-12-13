#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/frame-walk.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
PANIC=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_panic"{print "0x"$1; exit}')

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-frame-serial.log"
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

cat > /tmp/gdb-frames.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *$PANIC
continue
printf "=== panic hit, walking frames ===\n"
p/x \$x29
set \$fp = \$x29
printf "frame 1 (panic itself): lr="
p/x \$lr
printf "fp="
p/x *(unsigned long long *)\$fp
printf "lr="
p/x *(unsigned long long *)(\$fp + 8)
set \$fp = *(unsigned long long *)\$fp
printf "frame 2: fp="
p/x *(unsigned long long *)\$fp
printf "lr="
p/x *(unsigned long long *)(\$fp + 8)
set \$fp = *(unsigned long long *)\$fp
printf "frame 3: fp="
p/x *(unsigned long long *)\$fp
printf "lr="
p/x *(unsigned long long *)(\$fp + 8)
set \$fp = *(unsigned long long *)\$fp
printf "frame 4: lr="
p/x *(unsigned long long *)(\$fp + 8)
GDB
timeout 150 gdb-multiarch -q -batch -x /tmp/gdb-frames.cmd 2>&1 | tail -35
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "FRAME_WALK_DONE $(date)"
