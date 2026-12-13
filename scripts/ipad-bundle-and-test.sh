#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipad-bundle-and-test.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

BUNDLE="$W/out/ipad-trust.bundle"
S="$HOME/UniXNU/out/chenfeng/tree/scripts/bundle-ipsw-trust.py"
A="$HOME/UniXNU/out/ipsw/21H461/044-76040-038.dmg.trustcache"
B="$HOME/UniXNU/out/ipsw/21H461/044-76034-038.dmg.trustcache"
python3 "$S" "$BUNDLE" "$A" "$B" 2>&1 | tail -2
ls -l "$BUNDLE"
python3 "$W/scripts/validate-trustcache.py" "$BUNDLE" 2>&1 | tail -2
sha256sum "$BUNDLE" | cut -c1-32

ESP="$HOME/qemu-esp"
cd "$HOME/UniXNU" || exit 1
python3 scripts/qemu-entry/make-dt.py --armvirt --armcpu --smp 2 \
  --owned-memory-size 0x20000000 --trust-cache \
  --output "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt" 2>&1 | tail -1
cp -f "$BUNDLE" "$ESP/EFI/UniXNU/Payloads/kernel.macho.trustcache"
ls -l "$ESP/EFI/UniXNU/Payloads/"

SER="$HOME/qemu-ipad-tc-serial.log"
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
sleep 45
kill $QPID 2>/dev/null
wait $QPID 2>/dev/null
echo "== serial tail =="
tail -8 "$SER" 2>/dev/null | tr -d '\000'
echo "IPAD_BUNDLE_AND_TEST_DONE $(date)"
