#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/panic-log-dump.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
BASE=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_gPanicBase"{print "0x"$1; exit}')
SIZE=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_gPanicSize"{print "0x"$1; exit}')
echo "gPanicBase=$BASE gPanicSize=$SIZE"

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-paniclog-serial.log"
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
  -gdb tcp::1234 &
QPID=$!
sleep 25

cat > /tmp/gdb-paniclog.cmd <<GDB
set pagination off
set confirm off
target remote :1234
printf "=== panic log globals ===\n"
p/x *(unsigned long long *)$BASE
p/x *(unsigned int *)$SIZE
set \$base = *(unsigned long long *)$BASE
set \$size = *(unsigned int *)$SIZE
printf "base=%p size=%u\n", \$base, \$size
x/200s \$base
detach
GDB
timeout 90 gdb-multiarch -q -batch -x /tmp/gdb-paniclog.cmd 2>&1 | tail -60
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "PANIC_LOG_DUMP_DONE $(date)"
