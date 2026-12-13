#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-ref-build2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1
echo "=== full build $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-qemu" -j 16 > /tmp/qemu-build-full.log 2>&1
echo "rc=$?"
echo "== archive steps =="
grep -n "== kernel: archive" /tmp/qemu-build-full.log | head -20
echo "== failures =="
grep -n -i "failed\|error:\|not found\|symbol(s) not found\|SystemExit\|Traceback" /tmp/qemu-build-full.log | head -30
echo "== tail =="
tail -15 /tmp/qemu-build-full.log
echo "== result files =="
ls -l "$HOME/UniXNU/out/qemu/kernel/kernel.macho" 2>/dev/null
ls -l "$HOME/UniXNU/out/qemu/kernel/" 2>/dev/null | head
echo "QEMU_REF_BUILD2_DONE $(date)"
