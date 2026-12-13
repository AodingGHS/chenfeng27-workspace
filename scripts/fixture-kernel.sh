#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fixture-kernel.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

NOCTF="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "fixture kernel: $NOCTF"
ls -l "$NOCTF" 2>/dev/null || { echo "missing"; exit 1; }

ESP="$HOME/qemu-esp"
cp "$NOCTF" "$ESP/EFI/UniXNU/Payloads/kernel.macho"
echo "payload now the raw XNU image (no Apple kernelcache prelink):"
ls -l "$ESP/EFI/UniXNU/Payloads/"

SER="$HOME/qemu-fixture-serial.log"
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
sleep 30
cat > /tmp/gdb-fix.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "PC with the raw fixture kernel:\n"
p/x $pc
x/4i $pc
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-fix.cmd 2>&1 | tail -12
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -6 "$SER" 2>/dev/null | tr -d '\000'
echo "FIXTURE_KERNEL_DONE $(date)"
