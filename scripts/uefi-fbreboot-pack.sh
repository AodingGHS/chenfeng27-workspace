#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-fbreboot-pack.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
ls -l "$HOME/mu-silicium/Mu-chenfeng.img"
sha256sum "$HOME/mu-silicium/Mu-chenfeng.img"
echo
./unixnu vendor_boot -D "$HOME/UniXNU-chenfeng" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$W/build-logs/run/payload-fastboot.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-fbreboot.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-fbreboot.img"
echo "UEFI_FBREBOOT_PACK_DONE"
