#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-pmgr-break.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-apb-serial.log"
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
  -gdb tcp::1234 &
QPID=$!
sleep 40

cat > /tmp/gdb-apb.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "== where are we? ==\n"
p/x $pc
printf "== amfi pointer ==\n"
p/x *(unsigned long long *)0xfffffff0071c4718
printf "== sheng_pmgr observation ==\n"
p/x *(unsigned int *)0xfffffff007b0fd80
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-apb.cmd 2>&1 | tail -20
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -5 "$SER" 2>/dev/null | tr -d '\000'
echo "AMFI_PMGR_BREAK_DONE $(date)"
