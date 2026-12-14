#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-inventory.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== XNU console/display source files ==="
find "$F/out" -path '*osfmk/console/*' -name '*.c' 2>/dev/null | head -20
echo
echo "=== video_console / panic / GOP / framebuffer references in the fork tree ==="
grep -rln -i 'video_console\|gop_framebuffer\|GopFramebuffer\|panic_dialog\|panic screen\|framebuffer' \
  "$F/scripts" "$F/profiles" "$F/kits" 2>/dev/null | head -30
echo
echo "=== CONFIG flags mentioning console/display/video/gop/fb ==="
grep -rn 'CONFIG_XNU_\|CONFIG_.*VIDEO\|CONFIG_.*CONSOLE\|CONFIG_.*GOP\|CONFIG_.*FB\|CONFIG_.*PANIC' \
  "$F/profiles" "$F/kits" 2>/dev/null | grep -iE 'console|video|gop|frame|fb|panic|display|screen' | head -30
echo
echo "=== arm64 arch profile: console-related config fragments ==="
grep -rln -i 'console\|video\|gop\|panic' "$F/profiles/arch" 2>/dev/null | head -10
echo
echo "=== sheng/peridot display config (reference only, NOT to copy addresses) ==="
grep -rn -i 'framebuffer\|display\|gop\|console\|video' "$W/device-repos/UniXNU-chenfeng27-probe" 2>/dev/null | head -20
echo "DISPLAY_INVENTORY_DONE"
