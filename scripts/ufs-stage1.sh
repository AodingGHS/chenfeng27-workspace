#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-stage1.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SRC="$HOME/ref-UniXNU-odin/package/ufs"
DST="$HOME/chenfeng-local/drivers/ShengUfs"

echo "=== Info.plist of the reference UFS driver ==="
cat "$SRC/Info.plist"
echo
echo "=== copy into the local drivers dir ==="
rm -rf "$DST"
mkdir -p "$DST"
cp -f "$SRC"/* "$DST"/
ls -l "$DST" | head -16
echo
echo "=== board.toml: how are components/drivers selected? ==="
grep -nE "^\[|drivers|components|catalog" "$HOME/UniXNU-chenfeng/board.toml" | head -30
echo
echo "=== build-arm-driver.py: how does it find a local driver? ==="
grep -n "local\|catalog\|component" "$HOME/UniXNU/scripts/build-arm-driver.py" 2>/dev/null | head -15
echo "UFS_STAGE1_DONE"
