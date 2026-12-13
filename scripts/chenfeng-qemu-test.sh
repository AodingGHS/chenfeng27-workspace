#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-qemu-test.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
cp -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$ESP/EFI/UniXNU/Payloads/kernel.macho"
ls -l "$ESP/EFI/UniXNU/Payloads/kernel.macho"

SER="$HOME/qemu-chenfeng-port-serial.log"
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
sleep 35
cat > /tmp/gdb-cf.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "PC:\n"
p/x $pc
x/4i $pc
p/x $ESR_EL1
p/x $ELR_EL1
p/x $FAR_EL1
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-cf.cmd 2>&1 | tail -16
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -12 "$SER" 2>/dev/null | tr -d '\000'
echo "CHENFENG_QEMU_TEST_DONE $(date)"
