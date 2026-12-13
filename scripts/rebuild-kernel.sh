#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/rebuild-kernel.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

echo "== .config before =="
grep -E "CORECRYPTO14|ARMVIRT|ARMCPU" "$HOME/UniXNU/out/chenfeng/.config" 2>/dev/null

cd "$HOME/UniXNU" || exit 1
echo "== regenerate .config =="
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -2
grep -E "CORECRYPTO14|ARMVIRT|ARMCPU" "$HOME/UniXNU/out/chenfeng/.config" 2>/dev/null

echo "== rebuild kernel $(date) =="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 2>&1 | tail -12
echo "KERNEL_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
cp "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP payload updated"
echo "REBUILD_KERNEL_DONE $(date)"
