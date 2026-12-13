#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-build-archives.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU-qemu/configs/qemu_defconfig"
if ! grep -q "CONFIG_XNU_BUILD_ARCHIVES" "$F"; then
  printf '\n# the archive recipes in [kernel] archives must run, as on the tablets\nCONFIG_XNU_BUILD_ARCHIVES=y\n' >> "$F"
  echo "added CONFIG_XNU_BUILD_ARCHIVES=y"
fi
grep -n "BUILD_ARCHIVES" "$F"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1
./unixnu defconfig qemu_defconfig -D "$HOME/UniXNU-qemu" 2>&1 | tail -2
echo "=== build $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-qemu" -j 16 > /tmp/qemu-build3.log 2>&1
echo "rc=$?"
echo "== archive steps =="
grep -n "== kernel: archive" /tmp/qemu-build3.log | head -20
echo "== failures =="
grep -n -i "failed\|error:\|symbol(s) not found\|Traceback" /tmp/qemu-build3.log | head -20
echo "== tail =="
tail -12 /tmp/qemu-build3.log
ls -l "$HOME/UniXNU/out/qemu/kernel/kernel.macho" 2>/dev/null
echo "QEMU_BUILD_ARCHIVES_DONE $(date)"
