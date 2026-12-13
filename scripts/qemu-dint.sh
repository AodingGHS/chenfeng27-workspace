#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-dint.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-dint-serial.log"
INT="$HOME/qemu-int.log"
rm -f "$SER" "$INT"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"
qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu cortex-a710 -m 2048 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot \
  -d int -D "$INT" &
QPID=$!
sleep 45
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null

echo "== exception log size =="
wc -l "$INT" 2>/dev/null
echo "== the data abort entries (last ones) =="
grep -n "Taking exception\|Data abort\|ESR\|FAR\|ELR" "$INT" 2>/dev/null | tail -20
echo "== last 40 lines of the int log =="
tail -40 "$INT" 2>/dev/null
echo "QEMU_DINT_DONE $(date)"
