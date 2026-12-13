#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-trustcache2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
BUNDLE="/tmp/chenfeng-trust.bundle"
cp -f "$BUNDLE" "$ESP/EFI/UniXNU/Payloads/kernel.macho.trustcache"
cd "$HOME/UniXNU" || exit 1
python3 scripts/qemu-entry/make-dt.py --armvirt --armcpu --smp 2 \
  --owned-memory-size 0x20000000 --trust-cache \
  --output "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt" 2>&1 | tail -2
cp -f "$HOME/UniXNU/out/chenfeng/payload/payload.img" /dev/null 2>/dev/null
ls -l "$ESP/EFI/UniXNU/Payloads/"

SER="$HOME/qemu-tc2-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"
qemu-system-aarch64 \
  -M virt,gic-version=3 -cpu cortex-a710 -m 1024 -smp 2 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive if=none,id=esp,format=raw,readonly=on,file=fat:"$ESP" \
  -device virtio-blk-pci,drive=esp \
  -device ramfb -device qemu-xhci -device usb-kbd -nic none \
  -display none -serial "file:$SER" -monitor none -no-reboot &
QPID=$!
sleep 35
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -10 "$SER" 2>/dev/null | tr -d '\000'
echo "QEMU_TRUSTCACHE2_DONE $(date)"
