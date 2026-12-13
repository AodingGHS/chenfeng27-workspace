#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-ref-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1
echo "== configure the qemu reference device $(date) =="
./unixnu defconfig qemu_defconfig -D "$HOME/UniXNU-qemu" 2>&1 | tail -3
echo "== build its kernel $(date) =="
./unixnu build kernel -D "$HOME/UniXNU-qemu" -j 16 2>&1 | tail -25
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/qemu/kernel/kernel.macho" 2>/dev/null
echo "QEMU_REF_BUILD_DONE $(date)"
