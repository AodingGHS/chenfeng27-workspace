#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/console-wiring.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== arm64e arch profile patch series ==="
cat "$F/profiles/arch/arm64e/patches/xnu/series" 2>/dev/null | grep -v '^#' | head -40
echo
echo "=== video_console.c: how it gets the framebuffer (grep key symbols) ==="
grep -n 'PE_initialize_console\|boot_args\|Video\|vc_progress\|framebuffer\|FrameBuffer\|gPESave\|pe_initialize' \
  "$F/out/feeds/xnu-3199e8bc/osfmk/console/video_console.c" 2>/dev/null | head -25
echo
echo "=== serial_console.c / video_console.c compile guards ==="
grep -n -i 'CONFIG_\|#ifdef\|#ifndef' "$F/out/feeds/xnu-3199e8bc/osfmk/console/video_console.c" 2>/dev/null | head -15
echo
echo "=== console Makefile / osfmk Makefile listing console objects ==="
grep -rn 'video_console\|serial_console\|iso_font\|CONFIG_.*CONSOLE\|VCONS' "$F/out/feeds/xnu-3199e8bc/osfmk/conf" 2>/dev/null | head -20
echo
echo "=== what XNU config options exist for console ==="
grep -rn -i 'console\|vcons\|video' "$F/out/feeds/xnu-3199e8bc/osfmk/conf/MASTER" 2>/dev/null | head -15
echo "CONSOLE_WIRING_DONE"
