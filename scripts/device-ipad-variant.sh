#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-ipad-variant.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
cp -f "$DEV/board.toml" "$W/out/board-product.toml.bak"
echo "== board -> iPad 17.7.11 experiment track =="
python3 - "$DEV/board.toml" <<'PYEOF'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
updates = {
    "url": "https://updates.cdn-apple.com/2025SpringFCS/fullrestores/122-77166/DCA6CFE8-90E9-4B92-880D-3DE171798E40/iPad_Pro_HFR_17.7.11_21H461_Restore.ipsw",
    "product": "iPad7,1",
    "version": "17.7.11",
    "build": "21H461",
    "device_class": "j120ap",
    "chip_id": "0x8011",
    "board_id": "12",
}
for key, value in updates.items():
    pattern = re.compile(rf'^{key} = .*$', re.M)
    line = f'{key} = "{value}"' if not key.endswith("_id") or key == "device_class" else f'{key} = {value}'
    s = pattern.sub(line, s, count=1)
s = re.sub(r'kernelcache_sha256 = "[^"]*"',
           'kernelcache_sha256 = "f18b4df865405f2a287b84977d7aca745e056d656d9fc9df1662970ce2969de7"', s, count=1)
s = re.sub(r'trust_cache_sha256 = \[[^]]*\]',
           'trust_cache_sha256 = [\n  "7416ca4f8377146626bb284e2133c76bee6cb4e3ee0af5d648b186235a7323a7",\n]', s, count=1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("board -> iPad track")
PYEOF
sed -n '/^\[ipsw\]/,/^fetch/p' "$DEV/board.toml" | head -9
grep -n -A2 "trust_cache_sha256" "$DEV/board.toml" | head -3

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed" --skip-preflight -j 16 > /tmp/div-k.log 2>&1
echo "kernel rc=$?"
tail -2 /tmp/div-k.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/ipad-trust.bundle" -j 16 > /tmp/div-p.log 2>&1
echo "payload rc=$?"
tail -2 /tmp/div-p.log
echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$HOME/UniXNU/out/chenfeng/payload/payload.img" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-ipad.img" 2>&1 | tail -2
sha256sum "$W/out/vendor_boot-chenfeng-ipad.img"
ls -l "$W/out/vendor_boot-chenfeng-ipad.img"
echo "DEVICE_IPAD_VARIANT_DONE $(date)"
