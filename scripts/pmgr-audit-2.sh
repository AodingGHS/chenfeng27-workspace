#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pmgr-audit-2.log"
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
]'''
s = s[:start] + block + s[end:]
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("roots trimmed to ARMPlatform + apfs + corecrypto (AMFI/PMGR stay untouched originals)")
PYEOF
sed -n '/^roots = \[/,/^\]/p' "$DEV/board.toml"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== build with the real PMGR bridge, trimmed roots $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-pmgr2.log 2>&1
echo "rc=$?"
grep -n -i "Original executable differs\|PMGR\|audit\|error" "$HOME/UniXNU/out/chenfeng/logs/archive-09-build-platform-power.log" 2>/dev/null | tail -6
tail -4 /tmp/cf-pmgr2.log
echo "PMGR_AUDIT_2_DONE $(date)"
