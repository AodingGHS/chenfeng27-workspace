#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bzero-caller.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
BZ=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_bzero"{print "0x"$1; exit}')
echo "bzero=$BZ"
ESP="$HOME/qemu-esp"
SER="$HOME/qemu-bzc-serial.log"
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
  -S -gdb tcp::1234 &
QPID=$!
sleep 2
cat > /tmp/gdb-bzc.cmd <<GDB
set pagination off
set confirm off
set mi-async off
target remote :1234
hbreak *$BZ
continue
printf "=== first bzero call ===\n"
p/x \$x0
p/x \$x1
p/x \$lr
printf "=== caller frame ===\n"
p/x \$x29
p/x *(unsigned long long *)(\$x29 + 8)
GDB
timeout 200 gdb-multiarch -q -batch -x /tmp/gdb-bzc.cmd 2>&1 | tail -25
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "BZERO_CALLER_DONE $(date)"
