#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/embedded-components.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
K="$HOME/UniXNU/scripts/unixnu/kernel.py"
echo "=== kernel.py: component expansion ==="
sed -n '100,170p' "$K"
echo
echo "=== where component_specs comes from ==="
grep -rn "component_specs" "$HOME/UniXNU/scripts/unixnu/"*.py | head -10
echo
echo "=== how components get selected ==="
grep -rn "def components\|selected\|components =" "$HOME/UniXNU/scripts/unixnu/components.py" 2>/dev/null | head -12
echo "EMBEDDED_DONE"
