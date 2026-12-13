#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sheng-display-recipes.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU-sheng" || exit 1
echo "===== board.toml [kernel] ====="
grep -n -A40 "^\[kernel\]" board.toml | head -50
echo
echo "===== scripts/build-gop-framebuffer.py (head 60) ====="
sed -n '1,60p' scripts/build-gop-framebuffer.py
echo
echo "===== scripts/build-gop-legacy-display.py (head 40) ====="
sed -n '1,40p' scripts/build-gop-legacy-display.py
echo "SHENG_DISPLAY_RECIPES_DONE"
