#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipad-kernelcache-try2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
updates = {
    "product": "iPad7,1",
    "version": "17.7.11",
    "build": "21H461",
    "device_class": "j120ap",
    "chip_id": "0x8011",
    "board_id": "12",
}
for key, value in updates.items():
    pattern = re.compile(rf'^{key} = .*$', re.M)
    if pattern.search(s):
        s = pattern.sub(f'{key} = "{value}"' if key not in ("chip_id", "board_id") else f'{key} = {value}', s, count=1)
    else:
        print("missing key:", key)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("ipsw identity switched to the iPad reference")
PYEOF
sed -n '/^\[ipsw\]/,/^\[ipsw.sha256\]/p' "$DEV/board.toml" | head -10

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-ipad2.log 2>&1
echo "kernel rc=$?"
grep -n -i "error\|kernelcache" /tmp/cf-ipad2.log | tail -5
tail -3 /tmp/cf-ipad2.log
echo "IPAD_KERNELCACHE_TRY2_DONE $(date)"
