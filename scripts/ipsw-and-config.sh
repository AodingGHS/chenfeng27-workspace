#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipsw-and-config.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux

DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1

echo "===== 0. drop the placeholder kernelcache pin so the fetch can proceed ====="
python3 - "$DEV/board.toml" <<'EOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = s.replace('kernelcache_sha256 = "0000000000000000000000000000000000000000000000000000000000000000"',
              'kernelcache_sha256 = ""   # filled in after the first fetch (see STATUS.md)')
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("pin cleared")
EOF
grep -n "kernelcache_sha256" "$DEV/board.toml"

echo "===== 1. defconfig ====="
./unixnu defconfig chenfeng_defconfig -D "$DEV" 2>&1 | tail -10
echo "DEFCONFIG_RC=${PIPESTATUS[0]}"
ls -la "$DEV/.config" 2>/dev/null

echo "===== 2. ipsw fetch ====="
./unixnu ipsw fetch -D "$DEV" 2>&1 | tail -25
echo "IPSW_RC=${PIPESTATUS[0]}"

echo "===== 3. what came out ====="
find "$HOME/UniXNU/out" -maxdepth 6 -name "kernelcache*" -o -maxdepth 6 -name "*TrustCache*" -o -maxdepth 6 -name "DeviceTree*" 2>/dev/null | head -10
echo "===== 4. real kernelcache sha256 (for pinning later) ====="
for f in $(find "$HOME/UniXNU/out" -maxdepth 8 -name "kernelcache*" -type f | head -3); do
  echo "$(sha256sum "$f")"
done
echo "IPSW_AND_CONFIG_DONE"
