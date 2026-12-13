#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/reg-order.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
REG=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_register_crypto_functions"{print "0x"$1; exit}')
PANIC=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_panic"{print "0x"$1; exit}')
SHA=$(llvm-nm "$K" 2>/dev/null | awk '$3=="_SHA512_Init"{print "0x"$1; exit}')
echo "register_crypto_functions=$REG  SHA512_Init=$SHA  panic=$PANIC"

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-order-serial.log"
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

cat > /tmp/gdb-order.cmd <<GDB
set pagination off
set confirm off
target remote :1234
hbreak *$SHA
hbreak *$REG
printf "=== running to SHA512_Init (break 1) ===\n"
continue
printf "hit: \n"
x/i \$pc
printf "=== running to register_crypto_functions (break 2) ===\n"
continue
printf "hit: \n"
x/i \$pc
GDB
timeout 150 gdb-multiarch -q -batch -x /tmp/gdb-order.cmd 2>&1 | tail -30
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "REG_ORDER_DONE $(date)"
