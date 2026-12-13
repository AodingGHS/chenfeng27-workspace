#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipad-kernelcache-try.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

DEV="$HOME/UniXNU-chenfeng"
cp -f "$DEV/board.toml" /tmp/chenfeng-board-backup.toml
python3 - "$DEV/board.toml" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
replacements = [
    ('url = "https://updates.cdn-apple.com/2025FallFCS/fullrestores/122-77006/1158E502-D76D-4226-AA06-ED5E30CD1111/iPhone10,3,iPhone10,6_16.7.16_20H392_Restore.ipsw"',
     'url = "https://updates.cdn-apple.com/2025SpringFCS/fullrestores/122-77166/DCA6CFE8-90E9-4B92-880D-3DE171798E40/iPad_Pro_HFR_17.7.11_21H461_Restore.ipsw"'),
    ('kernelcache_sha256 = "2ec297bac95bcba01046fd0148e97e7e5885c05a6c18827f39f534ba375c1221"',
     'kernelcache_sha256 = "f18b4df865405f2a287b84977d7aca745e056d656d9fc9df1662970ce2969de7"'),
]
for old, new in replacements:
    if old in s:
        s = s.replace(old, new, 1)
    else:
        print("pattern not found:", old[:60])
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("board repointed to the iPad 17.7.11 kernelcache (experiment)")
PYEOF
grep -n "url = \|kernelcache_sha256" "$DEV/board.toml" | head -4

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel with the iPad kernelcache $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-ipad.log 2>&1
echo "kernel rc=$?"
grep -n -i "ipsw\|kernelcache\|error" /tmp/cf-ipad.log | tail -6
tail -3 /tmp/cf-ipad.log
echo "IPAD_KERNELCACHE_TRY_DONE $(date)"
