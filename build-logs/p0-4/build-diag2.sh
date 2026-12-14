#!/usr/bin/env bash
# P0-4: build the diagnostic firmware with UNIXNU_REPO pointing at the staging copy.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
LOG="$O/build-diag2.log"
exec >"$LOG" 2>&1
echo "build at $(date -Iseconds)"
echo "staging: $S"
export UNIXNU_REPO="$S"
echo "UNIXNU_REPO=$UNIXNU_REPO"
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
  echo "=== last build errors ==="
  grep -E 'ERROR|error' "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null | tail -15
fi
echo "BUILD_DIAG2_DONE rc=$rc"
