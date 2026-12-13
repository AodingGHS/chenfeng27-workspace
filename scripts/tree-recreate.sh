#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/tree-recreate.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

TREE="$HOME/UniXNU/out/chenfeng/tree"
echo "== delete the broken work tree so the next build recreates it =="
rm -rf "$TREE/.cache/xnu-work" && echo "removed .cache/xnu-work"
ls "$TREE/.cache" 2>/dev/null | head -5

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== rebuild from a fresh work tree $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/tree-rec.log 2>&1
echo "kernel rc=$?"
grep -n "error:\|patch failed" /tmp/tree-rec.log | head -5
tail -3 /tmp/tree-rec.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "TREE_RECREATE_DONE $(date)"
