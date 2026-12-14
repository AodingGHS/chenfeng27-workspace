#!/usr/bin/env bash
# P0-6A: build the reconstructed diag2 baseline in the new staging and compare modules.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a"
S=/home/sx/chenfeng-local/p06a.work
LOG="$O/build-baseline.log"
exec >"$LOG" 2>&1
echo "baseline build at $(date -Iseconds)"
export UNIXNU_REPO="$S"
echo "UNIXNU_REPO=$UNIXNU_REPO"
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
  grep -E 'error|Error' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | tail -8
  echo "BASELINE_BUILD_DONE rc=$rc"
  exit 0
fi
echo
echo "=== built modules ==="
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' | head -1)
DRV=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNURamDiskDxe.efi' | head -1)
echo "app: $APP"
ls -l "$APP" "$DRV" 2>/dev/null
sha256sum "$APP" "$DRV" 2>/dev/null
echo
echo "=== compare with the modules extracted from the diag2 image ==="
E="$O/extracted/p04-diag2"
ls -l "$E" 2>/dev/null
sha256sum "$E"/*.efi 2>/dev/null
echo
echo "=== image ==="
ls -l "$S/mu/Mu-chenfeng.img" 2>/dev/null
sha256sum "$S/mu/Mu-chenfeng.img" 2>/dev/null
echo "BASELINE_BUILD_DONE rc=$rc"
