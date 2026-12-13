#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-install.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export DEBIAN_FRONTEND=noninteractive
GW=$(ip route | awk '/^default/ {print $3; exit}')
echo "== apt install qemu =="
apt-get install -y --no-install-recommends qemu-system-arm qemu-efi-aarch64 2>&1 | tail -8
echo "rc=$?"
echo "== binaries =="
command -v qemu-system-aarch64
ls /usr/share/AAVMF 2>/dev/null | head -6
echo "QEMU_INSTALL_DONE"
