#!/usr/bin/env bash
# P0-6A: build the visibility-control image and verify it.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-6a"
S=/home/sx/chenfeng-local/p06a.work
LOG="$O/build-p06a.log"
exec >"$LOG" 2>&1
echo "P0-6A build at $(date -Iseconds)"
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
  echo "P06A_BUILD_DONE rc=$rc"
  exit 0
fi
echo
echo "=== built modules ==="
APP=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNU.efi' | head -1)
DRV=$(find "$S/mu/Build/chenfengPkg" -name 'UniXNURamDiskDxe.efi' | head -1)
ls -l "$APP" "$DRV"
sha256sum "$APP" "$DRV"
echo
echo "=== the build id string (60601) in the modules ==="
python3 - "$APP" "$DRV" <<'PY'
import sys
for p in sys.argv[1:]:
    d = open(p, 'rb').read()
    print(p.split('/')[-1], 'contains 60601:', b'60601' in d, '| contains 20261214:', b'20261214' in d)
PY
echo
echo "=== output image ==="
IMG="$W/out/Mu-chenfeng-p06a-visibility.img"
cp -f "$S/mu/Mu-chenfeng.img" "$IMG"
ls -l "$IMG"
sha256sum "$IMG"
echo
echo "=== P0-1 originals unchanged ==="
sha256sum "$W/out/Mu-chenfeng-p04-diag2.img" "$W/out/vendor_boot-chenfeng27-firstboot.img" 2>/dev/null
echo "P06A_BUILD_DONE rc=$rc"
