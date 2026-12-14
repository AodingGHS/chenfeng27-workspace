#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/verify-green2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$W"
python3 -B ios27/check_ci_identity.py "build-logs/ci-macos/run.log"
echo "exit=$?"
echo "VERIFY_GREEN2_DONE"
