#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/component-select.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== chenfeng repo files ==="
ls "$HOME/UniXNU-chenfeng/" | head -20
echo
echo "=== anything named components in the board repo ==="
grep -rn "components" "$HOME/UniXNU-chenfeng/" --include='*.toml' 2>/dev/null | head -10
echo
echo "=== components.py: selected() ==="
sed -n '60,110p' "$HOME/UniXNU/scripts/unixnu/components.py"
echo
echo "=== so the selection source ==="
grep -rn "def selected\|profile\[\|board\[\|soc\[" "$HOME/UniXNU/scripts/unixnu/components.py" | head -12
echo "COMPONENT_SELECT_DONE"
