#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sync-exc.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
H=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_sleh_synchronous"{print "0x"$1; exit}')
echo "sleh_synchronous=$H"
ESP="$HOME/qemu-esp"
SER="$HOME/qemu-sync-serial.log"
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
cat > /tmp/gdb-sync.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *$H
continue
printf "=== synchronous exception ===\n"
p/x \$ESR_EL1
p/x \$ELR_EL1
p/x \$FAR_EL1
p/x \$SPSR_EL1
info registers x0 x1 x2 x3 lr sp
GDB
timeout 150 gdb-multiarch -q -batch -x /tmp/gdb-sync.cmd 2>&1 | tail -25
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "SYNC_EXC_DONE $(date)"
