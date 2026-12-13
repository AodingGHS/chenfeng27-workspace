#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/product-rebuild2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
if [ -f /tmp/chenfeng-board-backup.toml ]; then
  cp -f /tmp/chenfeng-board-backup.toml "$DEV/board.toml"
  echo "board restored from the pre-experiment backup"
else
  echo "no backup found"
fi
sed -n '/^\[ipsw\]/,/^fetch/p' "$DEV/board.toml" | head -10
grep -n "kernelcache_sha256\|trust_cache_sha256" -A3 "$DEV/board.toml" | head -8

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/pr2-k.log 2>&1
echo "kernel rc=$?"
tail -2 /tmp/pr2-k.log
if [ -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" ]; then
  echo "=== payload $(date) ==="
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/chenfeng-trust.bundle" -j 16 > /tmp/pr2-p.log 2>&1
  echo "payload rc=$?"
  tail -2 /tmp/pr2-p.log
  echo "=== vendor_boot $(date) ==="
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -2
  sha256sum "$W/out/vendor_boot-chenfeng-xnu.img"
fi
echo "PRODUCT_REBUILD2_DONE $(date)"
