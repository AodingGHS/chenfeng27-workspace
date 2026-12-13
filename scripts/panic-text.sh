#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/panic-text.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
ADDR=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_paniclog_append_noflush"{print $1; exit}')
echo "paniclog_append_noflush at 0x$ADDR"
[ -z "$ADDR" ] && { echo "symbol missing"; exit 1; }

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-panictext-serial.log"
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

cat > /tmp/gdb-text.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *0x$ADDR
continue
printf "=== panic log append #1 ===\n"
info registers x0 x1
x/s \$x0
continue
printf "=== panic log append #2 ===\n"
x/s \$x0
continue
printf "=== panic log append #3 ===\n"
x/s \$x0
continue
printf "=== panic log append #4 ===\n"
x/s \$x0
GDB
timeout 180 gdb-multiarch -q -batch -x /tmp/gdb-text.cmd 2>&1 | tail -40
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "PANIC_TEXT_DONE $(date)"
