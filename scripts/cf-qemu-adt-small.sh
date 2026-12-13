#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/cf-qemu-adt-small.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
cd "$HOME/UniXNU" || exit 1

echo "== payload kernel + trust bundle into the ESP =="
rm -f /tmp/qk.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/qk.macho 2>/dev/null
cp -f /tmp/qk.macho "$ESP/EFI/UniXNU/Payloads/kernel.macho"
cp -f "$W/out/chenfeng-trust.bundle" "$ESP/EFI/UniXNU/Payloads/kernel.macho.trustcache"
ls -l "$ESP/EFI/UniXNU/Payloads/" | head

echo "== chenfeng identity, QEMU-sized memory =="
python3 "$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py" \
  --output "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt" \
  --dram-size 0x40000000 --owned-memory-size 0x20000000 \
  --chip-id 8015 --cpu-regs 0,0x100,0x200,0x300,0x400,0x500,0x600,0x700 \
  --psci-method smc --trust-cache 2>&1 | tail -2

SER="$HOME/qemu-cfsmall-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"
qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu cortex-a710 -m 2048 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot &
QPID=$!
sleep 40
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -12 "$SER" 2>/dev/null | tr -d '\000'
echo "CF_QEMU_ADT_SMALL_DONE $(date)"
