#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/wrapper-diag.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
T="$HOME/UniXNU/out/chenfeng/tree"
cd "$T" || exit 1
echo "=== objects before ==="
ls -lt --time-style=+%H:%M "$T/build/native-ufs/" 2>/dev/null | head -8
echo
echo "=== run the wrapper ==="
bash scripts/build-native-ufs.sh > /tmp/wrap.log 2>&1
echo "rc=$?"
echo "=== objects after ==="
ls -lt --time-style=+%H:%M "$T/build/native-ufs/" 2>/dev/null | head -8
echo
echo "=== first error in the log ==="
grep -n 'error:' /tmp/wrap.log | head -3
echo "WRAPPER_DIAG_DONE"
