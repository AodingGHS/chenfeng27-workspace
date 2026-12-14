#!/usr/bin/env bash
# P0-6A1: build the bounded-drain image (BUILD 60602).
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a1"
S=/home/sx/chenfeng-local/p06a1.work
LOG="$O/build-p06a1.log"
exec >"$LOG" 2>&1
echo "P0-6A1 build at $(date -Iseconds)"
export UNIXNU_REPO="$S"
cd "$S/mu"
rm -rf Build Conf/.cache
find "$S/mu" -name __pycache__ -type d -prune -exec rm -rf {} + 2>/dev/null || true
find "$S/package" -name __pycache__ -type d -prune -exec rm -rf {} + 2>/dev/null || true
mkdir -p Build
set +e
. "$HOME/mu-silicium/.venv/bin/activate" 2>/dev/null
python3 build_uefi.py -d chenfeng
rc=$?
set -e
echo "build rc=$rc"
if [ "$rc" -ne 0 ]; then
  grep -E 'error|Error' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | tail -10
  echo "P06A1_BUILD_DONE rc=$rc"
  exit 0
fi
echo
echo "=== built modules ==="
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' | head -1)
DRV=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNURamDiskDxe.efi' | head -1)
ls -l "$APP" "$DRV"
sha256sum "$APP" "$DRV"
echo
echo "=== output image ==="
IMG="$W/out/Mu-chenfeng-p06a1-visibility.img"
cp -f "$S/mu/Mu-chenfeng.img" "$IMG"
ls -l "$IMG"
sha256sum "$IMG"
echo
echo "=== preserved files still intact ==="
sha256sum "$W/out/Mu-chenfeng-p06a-visibility.img" "$W/out/Mu-chenfeng-p04-diag2.img" 2>/dev/null
echo "P06A1_BUILD_DONE rc=$rc"
