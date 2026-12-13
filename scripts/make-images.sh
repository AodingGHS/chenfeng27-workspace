#!/usr/bin/env bash
# Package the boot image and vendor_boot from whatever the payload step produced.
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/images.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export PATH="/opt/unixnu-linux/bin:$PATH"

cd "$HOME/UniXNU" || exit 1
DEV="$HOME/UniXNU-chenfeng"

echo "===== payload artifacts ====="
find "$HOME/UniXNU/out" -maxdepth 8 -name "*.img" -o -maxdepth 8 -name "kernel.macho*" 2>/dev/null | head -20
echo "-- payload volume size --"
find "$HOME/UniXNU/out" -maxdepth 8 -name "*payload*" -o -maxdepth 8 -name "*.volume" 2>/dev/null | head

echo "===== boot image (no ramdisk: payload lives in vendor_boot) ====="
./unixnu bootimg -D "$DEV" --ramdisk none --dtb "$W/out/chenfeng-firmware.dtb" -o "$W/out/Mu-chenfeng-xnu.img" 2>&1 | tail -20
echo "BOOTIMG_RC=${PIPESTATUS[0]}"

echo "===== vendor_boot with the built payload ====="
PAYLOAD=$(find "$HOME/UniXNU/out" -maxdepth 8 -name "payload.img" | head -1)
echo "payload.img: $PAYLOAD"
if [ -n "$PAYLOAD" ]; then
  SZ=$(stat -c %s "$PAYLOAD")
  echo "payload bytes: $SZ (0x$(printf %x "$SZ"))"
  ADDR=0x2000000
  echo "ramdisk addr: $ADDR (after the firmware dtb at 0x1f00000)"
  ./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" --ramdisk "$PAYLOAD" \
     --ramdisk-addr "$ADDR" -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -20
  echo "VNDRBOOT_RC=${PIPESTATUS[0]}"
  ls -l "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1
fi
echo "===== images done ====="
ls -l "$W/out" | tail -15
