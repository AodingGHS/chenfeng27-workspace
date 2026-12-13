#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/gdb-sample2g.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-2g-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

qemu-system-aarch64 \
  -M virt -cpu cortex-a72 -m 2048 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot \
  -gdb tcp::1234 &
QPID=$!
sleep 30

cat > /tmp/gdb-2g.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "=== PC with 2 GiB guest RAM ===\n"
info registers pc sp
x/6i $pc
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-2g.cmd 2>&1 | tail -14
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "=== serial tail ==="
tail -3 "$SER" 2>/dev/null | tr -d '\000'
echo "SAMPLE2G_DONE $(date)"
