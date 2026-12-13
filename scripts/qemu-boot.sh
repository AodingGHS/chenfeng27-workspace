#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-boot.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
SER="$HOME/qemu-serial.log"
rm -f "$SER"
cp /usr/share/AAVMF/AAVMF_VARS.fd "$HOME/qemu-vars.fd"

echo "===== qemu boot $(date) ====="
timeout 120 qemu-system-aarch64 \
  -machine virt,gic-version=3,secure=off \
  -cpu max -smp 2 -m 2G \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/AAVMF/AAVMF_CODE.fd \
  -drive if=pflash,format=raw,file="$HOME/qemu-vars.fd" \
  -drive file=fat:ro:"$ESP",format=raw,if=virtio \
  -display none -serial "file:$SER" -monitor none 2>&1 | tail -6
echo "qemu rc=$?"

echo "===== serial log size ====="
wc -c "$SER" 2>/dev/null

echo "===== first 40 lines ====="
head -40 "$SER" 2>/dev/null

echo "===== interesting markers ====="
grep -n -i "UNIXNU\|DARWINBOOT\|panic\|unable to find\|EFI Shell\|Boot" "$SER" 2>/dev/null | head -30

echo "===== last 40 lines ====="
tail -40 "$SER" 2>/dev/null
echo "QEMU_BOOT_DONE $(date)"
