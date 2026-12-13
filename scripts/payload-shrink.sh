#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/payload-shrink.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = s.replace('size_mib = 192',
              'size_mib = 64    # the vendor_boot partition is 96 MiB; 192 MiB does not fit\n'
              'ramdisk_compression = "uefi-chunks"')
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("size_mib 64 + uefi-chunks")
PYEOF
sed -n '/^\[payload\]/,/^\[/p' "$DEV/board.toml" | head -12

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "== payload $(date) =="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 2>&1 | tail -12
echo "PAYLOAD_RC=${PIPESTATUS[0]}"
ls -l "$HOME/UniXNU/out/chenfeng/payload/" 2>/dev/null
echo "PAYLOAD_SHRINK_DONE $(date)"
