#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-build4.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1

echo "== font include dir used by the panic patch =="
ls "$HOME/mu-silicium/Silicon/Silicium/SiliciumPkg/Library/FrameBufferSerialPortLib/Font.h" 2>/dev/null || echo "MISSING Font.h"

echo "== build payload with --uefi $(date) =="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 2>&1 | tail -25
echo "PAYLOAD_RC=${PIPESTATUS[0]}"

echo "== outputs =="
find "$HOME/UniXNU/out/chenfeng" -maxdepth 3 \( -name "*.img" -o -name "boot.json" \) 2>/dev/null | head
ls -l "$HOME/UniXNU/out/chenfeng/payload" 2>/dev/null
echo "PAYLOAD_BUILD4_DONE $(date)"
