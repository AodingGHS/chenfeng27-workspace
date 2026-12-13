#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-dramsize.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
cd "$HOME/UniXNU" || exit 1
echo "== regenerate the QEMU ADT with the guest's real DRAM size (1 GiB) =="
python3 scripts/qemu-entry/make-dt.py --armvirt --armcpu --smp 2 \
  --owned-memory-size 0x20000000 \
  --dram-size 0x40000000 \
  --output "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt" 2>&1 | tail -3
ls -l "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt"

SER="$HOME/qemu-dram-serial.log"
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
cat > /tmp/gdb-dram.cmd <<'GDB'
set pagination off
set confirm off
target remote :1234
printf "=== PC with dram-size 1 GiB ===\n"
info registers pc
x/4i $pc
detach
GDB
timeout 60 gdb-multiarch -q -batch -x /tmp/gdb-dram.cmd 2>&1 | tail -10
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -4 "$SER" 2>/dev/null | tr -d '\000'
echo "ADT_DRAMSIZE_DONE $(date)"
