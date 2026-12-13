#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/allow-missing.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "== allow-missing wiring =="
grep -rn "allow_missing\|allow-missing" scripts/unixnu/*.py kits/XnuPrelink/*.py 2>/dev/null | head -15
echo
echo "== prelink invocation builder =="
grep -rn -B8 -A12 "emit_prelink.py" scripts/unixnu/*.py | head -40
echo "ALLOW_MISSING_DONE"
