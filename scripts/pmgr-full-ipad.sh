#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pmgr-full-ipad.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU-chenfeng/scripts/build-platform-power.py"
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = s.replace("ORIGINAL_KERNELCACHE_SHA256 = '2ec297bac95bcba01046fd0148e97e7e5885c05a6c18827f39f534ba375c1221'",
              "ORIGINAL_KERNELCACHE_SHA256 = 'f18b4df865405f2a287b84977d7aca745e056d656d9fc9df1662970ce2969de7'")
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("platform-power pin -> the iPad kernelcache we now link")
PYEOF
grep -n "ORIGINAL_KERNELCACHE_SHA256 = " "$F" | head -2

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== kernel with the real PMGR bridge $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/cf-pmgrfull.log 2>&1
echo "rc=$?"
grep -n -i "PMGR\|audit\|Original executable\|error\|Traceback" /tmp/cf-pmgrfull.log | tail -8
tail -4 /tmp/cf-pmgrfull.log
echo "PMGR_FULL_IPAD_DONE $(date)"
