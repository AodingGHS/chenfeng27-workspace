#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-package-payload.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1
echo "=== build package $(date) ==="
./unixnu build package -D "$HOME/UniXNU-qemu" -j 16 > /tmp/qemu-package.log 2>&1
echo "package rc=$?"
tail -8 /tmp/qemu-package.log
echo "=== build payload $(date) ==="
./unixnu build payload -D "$HOME/UniXNU-qemu" --uefi "$HOME/mu-silicium" -j 16 > /tmp/qemu-payload.log 2>&1
echo "payload rc=$?"
tail -12 /tmp/qemu-payload.log
ls -l "$HOME/UniXNU/out/qemu/" 2>/dev/null | head -10
echo "QEMU_PACKAGE_PAYLOAD_DONE $(date)"
