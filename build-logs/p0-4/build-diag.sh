#!/usr/bin/env bash
# P0-4: build the diagnostic firmware in the staging copy (real exit code preserved).
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/p0-4"
S=/home/sx/chenfeng-local/p04diag
LOG="$O/build-diag.log"
exec >"$LOG" 2>&1
echo "build at $(date -Iseconds)"
echo "staging: $S"
echo
cd "$S/mu"
mkdir -p Build
echo "=== activate the Mu venv + build ==="
set +e
. "$HOME/mu-silicium/.venv/bin/activate" 2>/dev/null
python3 build_uefi.py -d chenfeng
rc=$?
set -e
echo "build rc=$rc"
echo
tail -40 "$S/mu/Build/BUILDLOG_chenfengPkg.txt" 2>/dev/null || true
echo
if [ "$rc" -eq 0 ] && [ -f "$S/mu/Mu-chenfeng.img" ]; then
  ls -l "$S/mu/Mu-chenfeng.img"
  sha256sum "$S/mu/Mu-chenfeng.img"
fi
echo "BUILD_DIAG_DONE rc=$rc"
