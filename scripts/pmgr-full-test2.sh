#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pmgr-full-test2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
HASH=$(sha256sum "$W/out/ipad-trust.bundle" | cut -d' ' -f1)
python3 - "$DEV/board.toml" "$HASH" <<'PYEOF'
import sys
p, digest = sys.argv[1], sys.argv[2]
s = open(p, encoding="utf-8").read()
start = s.index("trust_cache_sha256 = [")
end = s.index("]", start) + 1
block = f'trust_cache_sha256 = [\n  "{digest}",\n]'
s = s[:start] + block + s[end:]
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("allow-list -> iPad trust bundle", digest[:16])
PYEOF
grep -n -A2 "trust_cache_sha256" "$DEV/board.toml" | head -4

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/ipad-trust.bundle" -j 16 > /tmp/pmgr-pay2.log 2>&1
echo "payload rc=$?"
tail -3 /tmp/pmgr-pay2.log

ESP="$HOME/qemu-esp"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/pm2-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/pm2-k.macho 2>/dev/null
cp -f /tmp/pm2-k.macho "$ESP/EFI/UniXNU/Payloads/kernel.macho"
cp -f "$W/out/ipad-trust.bundle" "$ESP/EFI/UniXNU/Payloads/kernel.macho.trustcache"

SER="$HOME/qemu-pmgr2-serial.log"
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
echo "PMGR_FULL_TEST2_DONE $(date)"
