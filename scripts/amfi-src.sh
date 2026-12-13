#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-src.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "=== definition sites ==="
grep -rn "amfi_interface_register" "$X/osfmk" "$X/bsd" "$X/libkern" --include='*.c' --include='*.h' 2>/dev/null | head -10
echo
echo "=== the file that defines it (grep -l) ==="
f=$(grep -rl "amfi_interface_register" "$X" --include='*.c' 2>/dev/null | head -1)
echo "$f"
echo
echo "=== body ==="
grep -rn -B12 -A20 "amfi_interface_register" "$f" 2>/dev/null | head -60
echo "AMFI_SRC_DONE"
