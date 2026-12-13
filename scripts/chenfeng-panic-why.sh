#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-panic-why.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
PANIC=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_panic"{print "0x"$1; exit}')
ESP="$HOME/qemu-esp"
SER="$HOME/qemu-cf-why-serial.log"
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
  -S -gdb tcp::1234 &
QPID=$!
sleep 2
cat > /tmp/gdb-why2.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *$PANIC
continue
printf "=== panic ===\n"
p/x \$x0
p/x \$x1
x/s \$x1
p/x \$x2
p/x \$x3
p/x \$x4
p/x \$x5
p/x \$x6
p/x \$x7
printf "--- lr ---\n"
p/x \$lr
printf "--- frames ---\n"
set \$f = \$x29
p/x *(unsigned long long *)(\$f + 8)
set \$f = *(unsigned long long *)\$f
p/x *(unsigned long long *)(\$f + 8)
set \$f = *(unsigned long long *)\$f
p/x *(unsigned long long *)(\$f + 8)
GDB
timeout 150 gdb-multiarch -q -batch -x /tmp/gdb-why2.cmd 2>&1 | tail -30
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "CHENFENG_PANIC_WHY_DONE $(date)"
