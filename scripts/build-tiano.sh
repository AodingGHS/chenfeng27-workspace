#!/usr/bin/env bash
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/build-tiano.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
B="$HOME/mu-silicium/Mu_Basecore/BaseTools/Source/C"
echo "=== tree ==="
ls "$B" | head -20
echo
echo "=== make ==="
cd "$B"
make -j4 2>&1 | tail -20
echo "rc=$?"
echo
echo "=== resulting binaries ==="
ls -l "$B/bin/" 2>/dev/null | head -10
find "$B" -name 'TianoCompress' -type f 2>/dev/null | head -3
echo "BUILD_TIANO_DONE"
