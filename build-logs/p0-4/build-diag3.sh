#!/usr/bin/env bash
# P0-4: clean the stale Build/cache from the wrong-env build, then rebuild with UNIXNU_REPO.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
LOG="$O/build-diag3.log"
exec >"$LOG" 2>&1
echo "build at $(date -Iseconds)"
export UNIXNU_REPO="$S"
echo "UNIXNU_REPO=$UNIXNU_REPO"
echo
echo "=== clean stale build state ==="
rm -rf "$S/mu/Build"
rm -rf "$S/mu/Conf/.cache"
find "$S/mu" -name '__pycache__' -type d -prune -exec rm -rf {} + 2>/dev/null || true
find "$S/package" -name '__pycache__' -type d -prune -exec rm -rf {} + 2>/dev/null || true
echo "cleaned"
echo
cd "$S/mu"
mkdir -p Build
set +e
. "$HOME/mu-silicium/.venv/bin/activate" 2>/dev/null
python3 build_uefi.py -d chenfeng
rc=$?
set -e
echo "build rc=$rc"
echo
if [ "$rc" -eq 0 ] && [ -f "$S/mu/Mu-chenfeng.img" ]; then
  ls -l "$S/mu/Mu-chenfeng.img"
  sha256sum "$S/mu/Mu-chenfeng.img"
else
  echo "=== build errors ==="
  grep -E 'ERROR|error:' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | tail -12
fi
echo "BUILD_DIAG3_DONE rc=$rc"
