#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/vndrboot-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1
echo "== unixnu vendor_boot =="
./unixnu vendor_boot -D "$HOME/UniXNU-peridot" \
  --stock "$W/out/vendor_boot.img" \
  --ramdisk "$W/out/chenfeng-payload.img" \
  -o "$W/out/vendor_boot-chenfeng.img" 2>&1 | tail -30
echo "rc=$?"
ls -l "$W/out/vendor_boot-chenfeng.img" 2>&1
echo "VNDRBOOT_BUILD_DONE"
