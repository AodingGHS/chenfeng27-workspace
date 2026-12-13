#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/prng-single-provider.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
start = s.index("roots = [")
end = s.index("]", start) + 1
block = '''roots = [
  "com.apple.driver.AppleARMPlatform",
  "com.apple.filesystems.apfs",
  "com.apple.driver.AppleMobileFileIntegrity",
  "com.apple.driver.ApplePMGR",
  "com.apple.kext.CoreTrust",
  "com.apple.security.AppleImage4",
]'''
s = s[:start] + block + s[end:]
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("corecrypto removed from roots: the source provider is the only PRNG registrar")
PYEOF
sed -n '/^roots = \[/,/^\]/p' "$DEV/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-prng.log 2>&1
echo "kernel rc=$?"
tail -4 /tmp/cf-prng.log
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" -j 16 > /tmp/cf-prng-pay.log 2>&1
echo "payload rc=$?"
tail -3 /tmp/cf-prng-pay.log
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
ls -l "$PL" 2>/dev/null
rm -f /tmp/prng-k.macho
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/prng-k.macho 2>/dev/null
ls -l /tmp/prng-k.macho 2>/dev/null
cp -f /tmp/prng-k.macho "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho" 2>/dev/null && echo "ESP updated"
echo "PRNG_SINGLE_PROVIDER_DONE $(date)"
