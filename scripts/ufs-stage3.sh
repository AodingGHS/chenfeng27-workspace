#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-stage3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
G="$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py"

echo "=== generator: ufshc node? ==="
grep -n "ufshc\|UFS_HC\|UFS_PHY" "$G" | head -12
echo
echo "=== the arm-io children list ==="
grep -n "arm_io = node" -A30 "$G" | head -40
echo
echo "=== component selection in the kernel build ==="
grep -rn "component" "$HOME/UniXNU/scripts/unixnu/kernel.py" 2>/dev/null | head -12
echo
echo "=== board.toml [kernel] section ==="
sed -n '20,45p' "$HOME/UniXNU-chenfeng/board.toml"
echo "UFS_STAGE3_DONE"
