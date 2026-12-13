#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "=== find AppleARMCPU ==="
find "$X" -name 'AppleARMCPU*' 2>/dev/null | head
echo
echo "=== the panic string ==="
grep -rn "CPU configuration in device tree is invalid" "$X" 2>/dev/null | head
echo
echo "=== file body (lines 1-160 of the first hit) ==="
f=$(find "$X" -name 'AppleARMCPU.cpp' | head -1)
echo "file: $f"
sed -n '1,160p' "$f"
echo "ARMCPU_CHECK_DONE"
