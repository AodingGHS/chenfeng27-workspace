#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-fbreboot-build.log"
TMP="$W/build-logs/run"
mkdir -p "$(dirname "$LOG")" "$TMP"
exec >"$LOG" 2>&1

echo "=== rebuild the UEFI $(date) ==="
cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate 2>/dev/null
python3 build_uefi.py -d chenfeng 2>&1 | tail -6
ls -l Mu-chenfeng.img 2>/dev/null
sha256sum Mu-chenfeng.img 2>/dev/null

echo
echo "=== payload copy with the fastboot marker ==="
PAY="$HOME/UniXNU/out/chenfeng/payload/payload.img"
FB="$TMP/payload-fastboot.img"
cp -f "$PAY" "$FB"
printf 'reboot to fastboot\n' > "$TMP/fastboot.marker"
if command -v mcopy >/dev/null 2>&1; then
  MTOOLS_SKIP_CHECK=1 mcopy -o -i "$FB" "$TMP/fastboot.marker" ::/EFI/UniXNU/Payloads/fastboot 2>&1 | head -3
  MTOOLS_SKIP_CHECK=1 mdir -i "$FB" ::/EFI/UniXNU/Payloads 2>&1 | head -8
else
  echo "mtools missing"
fi

echo
echo "=== repack vendor_boot with the new UEFI + marker payload $(date) ==="
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
./unixnu vendor_boot -D "$HOME/UniXNU-chenfeng" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$FB" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad-fbreboot.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad-fbreboot.img" 2>/dev/null
echo "UEFI_FBREBOOT_BUILD_DONE $(date)"
