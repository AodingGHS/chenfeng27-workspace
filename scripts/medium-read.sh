#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/medium-read.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "===== fileset-reference-logged.py ====="
cat "$W/device-repos/UniXNU-chenfeng27/scripts/fileset-reference-logged.py"
echo
echo "===== build-platform-sleep-stub.py ====="
cat "$W/device-repos/UniXNU-chenfeng27/scripts/build-platform-sleep-stub.py"
echo
echo "===== CI.md (chenfeng27) ====="
cat "$W/device-repos/UniXNU-chenfeng27/CI.md"
echo
echo "===== sm8635-common README.md ====="
cat "$W/device-repos/UniXNU-sm8635-common/README.md"
echo
echo "===== timer node in sm8635.dtsi ====="
grep -n -A 8 'timer' "$W/device-repos/UniXNU-sm8635-common/dts/sm8635.dtsi" | head -20
echo "MEDIUM_READ_DONE"
