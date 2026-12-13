#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-boot3.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
IMG="$HOME/qemu-esp.img"
SER="$HOME/qemu-serial.log"

echo "===== build a real FAT image from the ESP tree ====="
rm -f "$IMG"
dd if=/dev/zero of="$IMG" bs=1M count=96 status=none
mformat -i "$IMG" -v UNIXNUQEMU ::
(cd "$ESP" && find . -type f | sed 's|^\./||') > /tmp/espfiles.txt
mmd -i "$IMG" ::/EFI ::/EFI/BOOT ::/EFI/UniXNU ::/EFI/UniXNU/Payloads ::/EFI/UniXNU/Drivers
while read -r f; do
  mcopy -i "$IMG" "$ESP/$f" "::/$f"
done < /tmp/espfiles.txt
mdir -i "$IMG" -/ :: | head -20

rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

echo "===== qemu boot attempt 3 $(date) ====="
timeout 150 qemu-system-aarch64 \
  -machine virt,gic-version=3 \
  -cpu max -smp 2 -m 2G \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive file="$IMG",format=raw,if=virtio,readonly=on \
  -display none -serial "file:$SER" -monitor none 2>&1 | tail -6
echo "qemu rc=$?"

echo "===== serial size ====="
wc -c "$SER" 2>/dev/null
echo "===== markers ====="
grep -n -i "UNIXNU\|DARWINBOOT\|panic\|unable to find\|BdsDxe\|Boot0001\|EFI Internal" "$SER" 2>/dev/null | head -40
echo "===== tail 30 ====="
tail -30 "$SER" 2>/dev/null | tr -d '\000'
echo "QEMU_BOOT3_DONE $(date)"
