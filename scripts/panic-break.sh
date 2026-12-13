#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/panic-break.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
echo "== _panic symbols =="
llvm-nm "$K" 2>/dev/null | grep -E " (_panic|_panic_with|_panic_trap_to_debugger)$" | head -10
echo
PANIC_ADDR=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_panic"{print $1; exit}')
echo "panic address: 0x$PANIC_ADDR"
[ -z "$PANIC_ADDR" ] && { echo "no _panic symbol"; exit 1; }

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-panicbreak-serial.log"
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

cat > /tmp/gdb-panic.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *0x$PANIC_ADDR
printf "=== waiting for panic ===\n"
continue
printf "=== panic() hit ===\n"
info registers pc x0 x1 x2 x3
x/s \$x0
printf "=== caller lr ===\n"
x/4i \$pc
GDB
timeout 180 gdb-multiarch -q -batch -x /tmp/gdb-panic.cmd 2>&1 | tail -30
echo "gdb rc=$?"
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "PANIC_BREAK_DONE $(date)"
