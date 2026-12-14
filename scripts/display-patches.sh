#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-patches.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== patches mentioning framebuffer/video/console/gop/display ==="
grep -rln -i 'framebuffer\|video_console\|gop\|boot_args.*video\|vc_progress\|PE_initialize_console\|display.*node\|framebuffer.*node' \
  "$F/patches" 2>/dev/null | head -20
echo
echo "=== the full arch patch list (tail, beyond line 40) ==="
grep -v '^#' "$F/profiles/arch/arm64e/patches/xnu/series" 2>/dev/null | tail -30
echo
echo "=== how many patches total in arch + os series ==="
grep -vc '^#' "$F/profiles/arch/arm64e/patches/xnu/series"
grep -vc '^#' "$F/profiles/os/ios-27.0.1-24A446/patches/xnu/series"
echo
echo "=== debug_screen.py / debug_terminal.py purpose (head) ==="
head -20 "$F/scripts/debug_screen.py" 2>/dev/null
echo "---"
head -20 "$F/scripts/debug_terminal.py" 2>/dev/null
echo "DISPLAY_PATCHES_DONE"
