#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/trustcache-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
TC="$HOME/UniXNU/out/ipsw/20H392/087-86698-044.dmg.trustcache"
H1=$(sha256sum "$HOME/UniXNU/out/ipsw/20H392/087-86593-047.dmg.trustcache" | cut -d' ' -f1)
H2=$(sha256sum "$TC" | cut -d' ' -f1)
python3 - "$DEV/board.toml" "$H1" "$H2" <<'PYEOF'
import sys
p, h1, h2 = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding="utf-8").read()
old = 'trust_cache_sha256 = []'
new = f'trust_cache_sha256 = [\n  "{h1}",\n  "{h2}",\n]'
if old in s:
    s = s.replace(old, new, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("trust_cache_sha256 populated")
else:
    print("pattern not found; current:")
    for line in s.splitlines():
        if "trust_cache_sha256" in line:
            print(" ", line)
PYEOF
grep -n -A3 "trust_cache_sha256" "$DEV/board.toml" | head -6

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== payload with trust cache $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$TC" -j 16 > /tmp/cf-tc.log 2>&1
echo "payload rc=$?"
grep -n -i "trust" /tmp/cf-tc.log | tail -5
tail -3 /tmp/cf-tc.log
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/tc-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/tc-k.macho 2>/dev/null
ls -l /tmp/tc-k.macho 2>/dev/null
cp -f /tmp/tc-k.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "TRUSTCACHE_BUILD_DONE $(date)"
