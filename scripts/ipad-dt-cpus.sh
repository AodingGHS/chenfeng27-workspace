#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ipad-dt-cpus.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== ipsw cache ==="
ls -la "$HOME/UniXNU/out/ipsw/21H461/" 2>/dev/null
echo
echo "=== firmware dtb used by the payload ==="
ls -la "$W/out/chenfeng-firmware.dtb" 2>/dev/null
echo
echo "=== dtc available? ==="
command -v dtc || echo "no dtc"
echo
echo "=== board.toml [payload.adt] ==="
sed -n '/^\[payload.adt\]/,/^\[[a-z]/p' "$HOME/UniXNU-chenfeng/board.toml"
echo "IPAD_DT_CPUS_DONE"
