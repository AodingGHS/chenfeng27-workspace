#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/product-rebuild.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
echo "== switch the board back to the product track (iPhone10,3 / iOS 16.7.16) =="
python3 - "$DEV/board.toml" <<'PYEOF'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
updates = {
    "url": "https://updates.cdn-apple.com/2025FallFCS/fullrestores/122-77006/1158E502-D76D-4226-AA06-ED5E30CD1111/iPhone10,3,iPhone10,6_16.7.16_20H392_Restore.ipsw",
    "product": "iPhone10,3",
    "version": "16.7.16",
    "build": "20H392",
    "device_class": "d22ap",
    "chip_id": "0x8015",
    "board_id": "12",
}
for key, value in updates.items():
    pattern = re.compile(rf'^{key} = .*$', re.M)
    line = f'{key} = "{value}"' if not key.endswith("_id") else f'{key} = {value}'
    s = pattern.sub(line, s, count=1)
s = re.sub(r'kernelcache_sha256 = "[^"]*"',
           'kernelcache_sha256 = "2ec297bac95bcba01046fd0148e97e7e5885c05a6c18827f39f534ba375c1221"', s, count=1)
# product track uses the iPhone trust bundle (already the allow-listed one)
s = re.sub(r'trust_cache_sha256 = \[[^]]*\]',
           'trust_cache_sha256 = [\n  "eb1475f643f45a974ebd40596f6e2b1cdf40205d2ca3c6094d774886099399c3",\n]', s, count=1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("board -> product track")
PYEOF
grep -n "^product\|^version\|^build\|^device_class\|^chip_id\|kernelcache_sha256\|trust_cache_sha256" "$DEV/board.toml" | head -8

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/pr-k.log 2>&1
echo "kernel rc=$?"
tail -2 /tmp/pr-k.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/chenfeng-trust.bundle" -j 16 > /tmp/pr-p.log 2>&1
echo "payload rc=$?"
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-xnu.img"
echo "PRODUCT_REBUILD_DONE $(date)"
