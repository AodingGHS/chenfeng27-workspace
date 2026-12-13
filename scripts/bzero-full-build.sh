#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bzero-full-build.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== force tree re-assembly so all three patches join the series =="
rm -rf "$HOME/UniXNU/out/chenfeng/tree" && echo "tree removed"
ls "$HOME/UniXNU/patches/xnu/" | grep zzzz

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/bfb-k.log 2>&1
echo "kernel rc=$?"
grep -n "error:\|patch failed" /tmp/bfb-k.log | head -3
tail -2 /tmp/bfb-k.log
echo "== confirm all patches landed =="
for marker in CHENFENG_NO_ZVA CHENFENG_ENTROPY_ORDER CHENFENG_PMGR_EARLY CHENFENG_KSTACK CHENFENG_NO_AMFI; do
  n=$(grep -rl "$marker" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work" 2>/dev/null | wc -l)
  echo "  $marker -> $n file(s)"
done
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/ipad-trust.bundle" -j 16 > /tmp/bfb-p.log 2>&1
echo "payload rc=$?"
echo "BZERO_FULL_BUILD_DONE $(date)"
