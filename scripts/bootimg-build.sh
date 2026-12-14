#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bootimg-build.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export HTTP_PROXY="http://$GW:7890" HTTPS_PROXY="http://$GW:7890"

echo "=== chenfeng.toml in mu-silicium? ==="
ls -l "$HOME/mu-silicium/Resources/Configs/chenfeng.toml" 2>/dev/null || echo "missing -> copying"
cp -f "$W/chenfeng-mu/Resources/Configs/chenfeng.toml" "$HOME/mu-silicium/Resources/Configs/chenfeng.toml" 2>/dev/null || true
ls -l "$HOME/mu-silicium/Resources/Configs/chenfeng.toml" 2>/dev/null

echo
echo "=== build the boot.img ==="
cd "$HOME/UniXNU-fork"
./unixnu bootimg \
  -D "$W/device-repos/UniXNU-chenfeng27" \
  --uefi "$HOME/mu-silicium" \
  --fd "$W/out/SILICIUM_UEFI.fd" \
  --dtb "$W/build-logs/firstboot/hardware.dtb" \
  -o "$W/out/boot-chenfeng27-firstboot.img" 2>&1 | tail -15
echo "rc=$?"
ls -l "$W/out/boot-chenfeng27-firstboot.img" 2>/dev/null && sha256sum "$W/out/boot-chenfeng27-firstboot.img"
echo "BOOTIMG_BUILD_DONE"
