#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-final.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

BUNDLE="/tmp/chenfeng-trust.bundle"
python3 "$W/scripts/validate-trustcache.py" "$BUNDLE" 2>&1 | tail -3
HASH=$(sha256sum "$BUNDLE" | cut -d' ' -f1)
echo "bundle sha256: $HASH"

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" "$HASH" <<'PYEOF'
import re, sys
p, digest = sys.argv[1], sys.argv[2]
s = open(p, encoding="utf-8").read()
start = s.index("trust_cache_sha256 = [")
end = s.index("]", start) + 1
block = f'trust_cache_sha256 = [\n  "{digest}",\n]'
s = s[:start] + block + s[end:]
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("allow-list now holds the bundle hash")
PYEOF
grep -n -A3 "trust_cache_sha256" "$DEV/board.toml" | head -5

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== payload with the proper bundle $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$BUNDLE" -j 16 > /tmp/cf-tcf.log 2>&1
echo "payload rc=$?"
grep -n -i "trust" /tmp/cf-tcf.log | tail -3
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/tcf.tc
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho.trustcache /tmp/tcf.tc 2>/dev/null
ls -l /tmp/tcf.tc 2>/dev/null
python3 "$W/scripts/validate-trustcache.py" /tmp/tcf.tc 2>&1 | tail -3

echo "=== vendor_boot $(date) ==="
./unixnu vendor_boot -D "$DEV" --stock "$W/out/vendor_boot.img" \
  --ramdisk "$PL" --ramdisk-addr 0x2000000 \
  -o "$W/out/vendor_boot-chenfeng-xnu.img" 2>&1 | tail -3
ls -l "$W/out/vendor_boot-chenfeng-xnu.img" 2>/dev/null
echo "TRUSTCACHE_FINAL_DONE $(date)"
