#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-ipad-final.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1

echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/ipad-trust.bundle" -j 16 > /tmp/dif-p.log 2>&1
echo "payload rc=$?"
tail -2 /tmp/dif-p.log
python3 - <<'EOF'
import json, pathlib
p = pathlib.Path.home()/"UniXNU/out/chenfeng/payload/payload.json"
if p.is_file():
    d = json.loads(p.read_text())
    print("payload kernel:", d.get("payload_kernel_sha256"))
    print("trust cache   :", d.get("trust_cache_sha256"))
EOF

echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad.img"
ls -l "$W/out/vendor_boot-chenfeng-ipad.img"

echo "=== restore the bring-up patches for future builds ==="
for p in zzzz-chenfeng-bringup zzzz-chenfeng-bzero zzzz-chenfeng-kstack; do
  if [ -f "/tmp/$p.patch.disabled" ]; then
    mv -f "/tmp/$p.patch.disabled" "$HOME/UniXNU/patches/xnu/$p.patch"
  fi
done
ls "$HOME/UniXNU/patches/xnu/" | grep zzzz
echo "DEVICE_IPAD_FINAL_DONE $(date)"
