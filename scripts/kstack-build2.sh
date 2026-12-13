#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/kstack-build2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== force tree re-assembly so the kstack patch joins the series =="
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
./unixnu build kernel -D "$DEV" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/kstack2.log 2>&1
echo "kernel rc=$?"
grep -n "error:\|patch failed" /tmp/kstack2.log | head -3
tail -2 /tmp/kstack2.log
echo "== confirm the kstack patch landed =="
grep -c "CHENFENG_KSTACK" "$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/osfmk/mach/arm/vm_param.h" 2>/dev/null
echo "=== payload $(date) ==="
./unixnu build payload -D "$DEV" --uefi "$HOME/mu-silicium" --trust-cache "$W/out/ipad-trust.bundle" -j 16 > /tmp/kstack2-p.log 2>&1
echo "payload rc=$?"
echo "KSTACK_BUILD2_DONE $(date)"
