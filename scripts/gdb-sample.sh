#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gdb-sample.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-gdb-serial3.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

echo "===== boot and let it run 30 s, then sample the PC ====="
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
sleep 30

cat > /tmp/gdb3.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "=== sample 1 ===\n"
info registers pc sp lr
x/10i $pc
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb3.cmd 2>&1 | tail -30
sleep 5

cat > /tmp/gdb4.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "=== sample 2 ===\n"
info registers pc sp lr
x/10i $pc
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb4.cmd 2>&1 | tail -30

kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "===== serial tail ====="
tail -4 "$SER" 2>/dev/null | tr -d '\000'
echo "GDB_SAMPLE_DONE $(date)"
