#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/shengufs-clone.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
GW=$(ip route | awk '/^default/ {print $3; exit}')
export https_proxy="http://$GW:7890" http_proxy="http://$GW:7890"
cd "$HOME/chenfeng-local/drivers" || exit 1
echo "=== back up the odin copy ==="
rm -rf /tmp/NativeUfs-odin
cp -a NativeUfs /tmp/NativeUfs-odin
echo "backup: /tmp/NativeUfs-odin"
echo
echo "=== clone ShengUfs at the pinned revision ==="
rm -rf ShengUfs-src
timeout 240 git clone --quiet https://github.com/UniXNU/ShengUfs.git ShengUfs-src 2>&1 | tail -3
echo "clone rc=$?"
cd ShengUfs-src || exit 1
git checkout --quiet 8f7ea0f20edef952a62233275c2e1ac659f281e2 2>&1 | tail -2
echo "HEAD: $(git rev-parse HEAD)"
echo
echo "=== files ==="
ls | head -20
echo
echo "=== SM8550 constants ==="
grep -n 'UFS_HC_BASE\|UFS_PHY_BASE\|GCC_UFS_PHY_AXI_ENABLE\|GCC_UFS_PHY_AHB_ENABLE\|NATIVE_UFS_STREAM\|GCC_UFS_PHY_GDSCR' GccUfs.h 2>/dev/null | head -12
echo "SHENGUFS_CLONE_DONE"
