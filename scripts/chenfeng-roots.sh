#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-roots.log"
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
  "com.apple.kec.corecrypto",
  "com.apple.driver.AppleMobileFileIntegrity",
  "com.apple.driver.ApplePMGR",
  "com.apple.kext.CoreTrust",
  "com.apple.security.AppleImage4",
]'''
s = s[:start] + block + s[end:]
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("roots expanded")
PYEOF
sed -n '/^\[kernel.prelink\]/,/^\[firmware\]/p' "$DEV/board.toml" | head -16

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== build $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/chenfeng-roots.log 2>&1
echo "rc=$?"
grep -n -i "root\|error\|failed" /tmp/chenfeng-roots.log | tail -12
tail -5 /tmp/chenfeng-roots.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "CHENFENG_ROOTS_DONE $(date)"
