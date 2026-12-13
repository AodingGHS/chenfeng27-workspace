#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/panic-why.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
PANIC_ADDR=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_panic"{print $1; exit}')

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-panicwhy-serial.log"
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

cat > /tmp/gdb-why.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *0x$PANIC_ADDR
continue
printf "=== panic() arguments ===\n"
info registers pc lr sp x0 x1 x2 x3 x4 x5 x6 x7
printf "--- x1 as string ---\n"
x/s \$x1
printf "--- caller instruction ---\n"
x/6i \$lr
printf "--- stack (8 words) ---\n"
x/8gx \$sp
printf "--- backtrace ---\n"
bt
GDB
timeout 180 gdb-multiarch -q -batch -x /tmp/gdb-why.cmd 2>&1 | tail -45
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "PANIC_WHY_DONE $(date)"
