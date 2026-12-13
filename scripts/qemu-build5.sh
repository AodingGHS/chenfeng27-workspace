#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-build5.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1
echo "=== build with the patched ArmCpu $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-qemu" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/qemu-build5.log 2>&1
echo "rc=$?"
grep -n "referenced from\|symbol(s) not found" /tmp/qemu-build5.log | head -10
echo "== tail =="
tail -10 /tmp/qemu-build5.log
ls -l "$HOME/UniXNU/out/qemu/kernel/kernel.macho" 2>/dev/null
echo "QEMU_BUILD5_DONE $(date)"
