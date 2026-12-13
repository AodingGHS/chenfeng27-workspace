#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/patch-build-test.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== force tree re-assembly so the new patch is in the series =="
rm -rf "$HOME/UniXNU/out/chenfeng/tree" && echo "tree removed"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
DEV="$HOME/UniXNU-chenfeng"
cd "$HOME/UniXNU" || exit 1
echo "=== kernel $(date) ==="
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/pbt-k.log 2>&1
echo "kernel rc=$?"
grep -n "error:\|patch failed\|zzzz-chenfeng" /tmp/pbt-k.log | head -6
tail -3 /tmp/pbt-k.log
echo "== confirm the patch landed in the work tree =="
grep -c "CHENFENG_PMGR_EARLY" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/arm64/loose_ends.c" 2>/dev/null
grep -c "CHENFENG_ENTROPY_ORDER" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/prng/entropy.c" 2>/dev/null
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/ipad-trust.bundle" -j 16 > /tmp/pbt-p.log 2>&1
echo "payload rc=$?"
tail -2 /tmp/pbt-p.log
echo "PATCH_BUILD_TEST_DONE $(date)"
