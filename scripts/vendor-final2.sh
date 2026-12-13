#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/vendor-final2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
cd "$HOME/UniXNU" || exit 1
echo "=== payload (AMNM ADT) $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/chenfeng-trust.bundle" -j 16 > /tmp/vf-p.log 2>&1
echo "payload rc=$?"
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$PL" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -2
ls -l "$W/out/vendor_boot-chenfeng-xnu.img"
sha256sum "$W/out/vendor_boot-chenfeng-xnu.img"
echo
echo "== payload contents =="
MTOOLS_SKIP_CHECK=1 mdir -i "$PL" -/ :: 2>/dev/null | grep -i -E "kernel|trust|toml" | head -6
echo "VENDOR_FINAL2_DONE $(date)"
