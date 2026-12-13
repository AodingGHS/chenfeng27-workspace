#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/clean-rebuild.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
cd "$HOME/UniXNU" || exit 1

echo "=== clean the tree and build products $(date) ==="
./unixnu clean -D "$DEV" 2>&1 | tail -3 || echo "clean returned $?"
ls -d "$HOME/UniXNU/out/chenfeng/tree" 2>/dev/null || echo "tree removed"

echo
echo "=== rebuild the driver archive via the build's own step ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > /tmp/clean_1.log 2>&1
echo "pass1 rc=$?"
grep -n 'error:' /tmp/clean_1.log | head -5
tail -3 /tmp/clean_1.log
echo "CLEAN_REBUILD_DONE $(date)"
