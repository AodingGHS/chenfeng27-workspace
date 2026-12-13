#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/full-tree-rebuild.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== remove the whole assembled tree so the driver rebuilds it from the repo =="
rm -rf "$HOME/UniXNU/out/chenfeng/tree" && echo "tree removed"

export PATH="/opt/unixnu-linux/bin:$PATH"
export UNIXNU_TOOLCHAIN=/opt/unixnu-linux
export UNIXNU_UEFI="$HOME/mu-silicium"
GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"
export CHENFENG_PMGR_FULL=1
cd "$HOME/UniXNU" || exit 1
echo "=== full rebuild $(date) ==="
./unixnu build kernel -D "$HOME/UniXNU-chenfeng" --local-drivers "$HOME/chenfeng-local/drivers" -j 16 > /tmp/full-tree.log 2>&1
echo "kernel rc=$?"
grep -n "error:\|patch failed" /tmp/full-tree.log | head -5
tail -4 /tmp/full-tree.log
ls -l "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null
echo "FULL_TREE_REBUILD_DONE $(date)"
