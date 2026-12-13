#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-payload.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/UniXNU" || exit 1
echo "== payload options mentioning chip id =="
./unixnu build payload --help 2>&1 | grep -i -A2 "chip" | head -10
echo "=== build payload $(date) ==="
./unixnu build payload -D "$HOME/UniXNU-qemu" --uefi "$HOME/mu-silicium" \
  --unique-chip-id 0123456789abcdef -j 16 > /tmp/qemu-payload.log 2>&1
echo "payload rc=$?"
tail -15 /tmp/qemu-payload.log
ls -l "$HOME/UniXNU/out/qemu/payload/" 2>/dev/null | head
echo "QEMU_PAYLOAD_DONE $(date)"
