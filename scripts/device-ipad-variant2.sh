#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-ipad-variant2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

# The PMGR contract audit is tied to the prelink layout; the 32-page kernel
# stack shifts it, so hold that patch aside for this variant.
mv -f "$HOME/UniXNU/patches/xnu/zzzz-chenfeng-kstack.patch" /tmp/zzzz-chenfeng-kstack.patch.disabled 2>/dev/null
echo "kstack patch set aside"
ls "$HOME/UniXNU/patches/xnu/" | grep zzzz

echo "== force tree re-assembly =="
rm -rf "$HOME/UniXNU/out/chenfeng/tree" && echo "tree removed"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed" --skip-preflight -j 16 > /tmp/div2-k.log 2>&1
echo "kernel rc=$?"
grep -n "Original executable differs\|error:" /tmp/div2-k.log | head -3
tail -2 /tmp/div2-k.log
if [ -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.json" ]; then
  sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
fi
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/ipad-trust.bundle" -j 16 > /tmp/div2-p.log 2>&1
echo "payload rc=$?"
tail -2 /tmp/div2-p.log
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad.img"
echo "DEVICE_IPAD_VARIANT2_DONE $(date)"
