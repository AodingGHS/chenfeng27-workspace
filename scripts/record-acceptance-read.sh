#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/record-acceptance.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== porting.toml (device repo) current tail ==="
tail -20 "$W/device-repos/UniXNU-chenfeng27/porting.toml" 2>/dev/null
echo
echo "=== loader-header.md (workspace) line count ==="
wc -l "$W/build-logs/sm8635/ios-27.0.1-24A446/loader-header.md" 2>/dev/null
echo "RECORD_ACCEPTANCE_READ_DONE"
