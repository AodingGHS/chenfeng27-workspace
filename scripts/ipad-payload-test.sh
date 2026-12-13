#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipad-payload-test.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== 21H461 trust caches =="
ls -l "$HOME/UniXNU/out/ipsw/21H461/"*.trustcache 2>/dev/null | head -5
echo
BUNDLE="$W/out/ipad-trust.bundle"
S="$HOME/UniXNU/out/chenfeng/tree/scripts/bundle-ipsw-trust.py"
mapfile -t TCS < <(ls "$HOME/UniXNU/out/ipsw/21H461/"*.trustcache 2>/dev/null)
if [ ${#TCS[@]} -gt 0 ]; then
  python3 "$S" "$BUNDLE" "${TCS[@]}" 2>&1 | tail -2
  ls -l "$BUNDLE" 2>/dev/null
  python3 "$W/scripts/validate-trustcache.py" "$BUNDLE" 2>&1 | tail -2
else
  echo "no trust caches fetched for 21H461"
fi

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== payload $(date) ==="
TCARG=""
[ -f "$BUNDLE" ] && TCARG="--trust-cache $BUNDLE"
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" $TCARG -j 16 > /tmp/ipad-pay.log 2>&1
echo "payload rc=$?"
tail -3 /tmp/ipad-pay.log
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
ls -l "$PL" 2>/dev/null

ESP="$HOME/qemu-esp"
rm -f /tmp/ipad-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/ipad-k.macho 2>/dev/null
cp -f /tmp/ipad-k.macho "$ESP/EFI/UniXNU/Payloads/kernel.macho"
[ -f "$BUNDLE" ] && cp -f "$BUNDLE" "$ESP/EFI/UniXNU/Payloads/kernel.macho.trustcache"
python3 "$DEV/scripts/make-chenfeng-adt.py" \
  --output "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt" \
  --dram-size 0x40000000 --owned-memory-size 0x20000000 \
  --chip-id 8015 --cpu-regs 0,0x100,0x200,0x300,0x400,0x500,0x600,0x700 \
  --psci-method smc --trust-cache 2>&1 | tail -1

SER="$HOME/qemu-ipad-serial.log"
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
echo "IPAD_PAYLOAD_TEST_DONE $(date)"
