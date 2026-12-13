#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gdb-entry.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-gdb-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

echo "===== start QEMU paused with gdbserver ====="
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

echo "===== gdb: run to the kernel entry printed by DarwinBoot ====="
cat > /tmp/gdb.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
hbreak *0x4B810488
printf "--- continued, waiting for entry ---\n"
continue
printf "--- stopped ---\n"
info registers pc sp x0 x1 x2
x/8i $pc
GDB
timeout 120 gdb-multiarch -q -batch -x /tmp/gdb.cmd 2>&1 | tail -30
echo "gdb rc=$?"

echo "===== serial tail (did the kernel banner run?) ====="
tail -6 "$SER" 2>/dev/null | tr -d '\000'

kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "GDB_ENTRY_DONE $(date)"
