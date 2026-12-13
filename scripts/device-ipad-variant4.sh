#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-ipad-variant4.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
DEV="$HOME/UniXNU-chenfeng"
KC="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
cd "$HOME/UniXNU" || exit 1

echo "=== pass 1: iPad kernel with the PMGR stub (so the audit sees an iPad candidate) $(date) ==="
unset CHENFENG_PMGR_FULL
rm -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > /tmp/div4-k1.log 2>&1
echo "pass1 rc=$?"
tail -2 /tmp/div4-k1.log

echo "=== pass 2: same kernel with the real PMGR bridge $(date) ==="
export CHENFENG_PMGR_FULL=1
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" \
  --kernelcache "$KC" --skip-preflight -j 16 > /tmp/div4-k2.log 2>&1
echo "pass2 rc=$?"
grep -n "PASS:\|Original executable differs\|error:" /tmp/div4-k2.log | tail -5
tail -2 /tmp/div4-k2.log
sha256sum "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "DEVICE_IPAD_VARIANT4_DONE $(date)"
