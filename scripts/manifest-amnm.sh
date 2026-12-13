#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/manifest-amnm.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/scripts/make-chenfeng-adt.py" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = """        # Read by the original AppleImage4 at start-up; present and empty here.
        node('manifest-properties')])"""
new = """        # Read by the original AppleImage4 at start-up.  AMNM is the
        # allow-mix-n-match flag of the image4 manifest; without it the kext
        # panics with "failed to get mix-n-match policy".
        node('manifest-properties', [('AMNM', struct.pack('<I', 1))])])"""
if "AMNM" in s:
    print("already patched")
elif old in s:
    open(p, "w", encoding="utf-8", newline="\n").write(s.replace(old, new, 1))
    print("manifest-properties now carries AMNM=1")
else:
    raise SystemExit("anchor not found")
PYEOF
grep -n -A3 "manifest-properties" "$DEV/scripts/make-chenfeng-adt.py" | head -8

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== payload with AMNM $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/chenfeng-trust.bundle" -j 16 > /tmp/cf-amnm.log 2>&1
echo "payload rc=$?"
grep -n -i "adt" /tmp/cf-amnm.log | tail -2

ESP="$HOME/qemu-esp"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/amnm-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/amnm-k.macho 2>/dev/null
cp -f /tmp/amnm-k.macho "$ESP/EFI/UniXNU/Payloads/kernel.macho"
cp -f "$W/out/chenfeng-trust.bundle" "$ESP/EFI/UniXNU/Payloads/kernel.macho.trustcache"
python3 "$DEV/scripts/make-chenfeng-adt.py" \
  --output "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt" \
  --dram-size 0x40000000 --owned-memory-size 0x20000000 \
  --chip-id 8015 --cpu-regs 0,0x100,0x200,0x300,0x400,0x500,0x600,0x700 \
  --psci-method smc --trust-cache 2>&1 | tail -1

SER="$HOME/qemu-amnm-serial.log"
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
tail -6 "$SER" 2>/dev/null | tr -d '\000'
echo "MANIFEST_AMNM_DONE $(date)"
