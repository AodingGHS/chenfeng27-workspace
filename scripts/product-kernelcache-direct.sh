#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/product-kernelcache-direct.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
KC="$HOME/UniXNU/out/ipsw/20H392/kernelcache.decompressed"
ls -l "$KC"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel with the cached kernelcache $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > /tmp/pkd.log 2>&1
echo "kernel rc=$?"
tail -3 /tmp/pkd.log
if [ -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" ]; then
  sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
  echo "=== payload ==="
  ./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/chenfeng-trust.bundle" -j 16 > /tmp/pkd-p.log 2>&1
  echo "payload rc=$?"
  echo "=== vendor_boot ==="
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
    --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
    -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -2
  sha256sum "$W/out/vendor_boot-chenfeng-xnu.img"
fi
echo "PRODUCT_KERNELCACHE_DIRECT_DONE $(date)"
