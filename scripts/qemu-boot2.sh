#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-boot2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

echo "===== qemu boot attempt 2 $(date) ====="
timeout 150 qemu-system-aarch64 \
  -machine virt,gic-version=3 \
  -cpu max -smp 2 -m 2G \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive file=fat:ro:"$ESP",if=virtio,readonly=on \
  -display none -serial "file:$SER" -monitor none 2>&1 | tail -6
echo "qemu rc=$?"

echo "===== serial size ====="
wc -c "$SER" 2>/dev/null
echo "===== markers ====="
grep -n -i "UNIXNU\|DARWINBOOT\|panic\|unable to find\|BdsDxe\|EFI" "$SER" 2>/dev/null | head -40
echo "===== tail 40 ====="
tail -40 "$SER" 2>/dev/null
echo "QEMU_BOOT2_DONE $(date)"
