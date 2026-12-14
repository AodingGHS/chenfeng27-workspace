#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/defconfig-display.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== chenfeng27_defconfig ==="
cat "$W/device-repos/UniXNU-chenfeng27/configs/chenfeng27_defconfig"
echo
echo "=== is video_console.o in the built kernel? ==="
find "$F/out/chenfeng27/ios-27.0.1-24A446/chenfeng27/tree/build" -name 'video_console.o' 2>/dev/null | head -3
echo
echo "=== MACH config flags referencing video/console (in XNU conf) ==="
grep -rn -i 'vc_progress\|MACH_VIDEO\|vcons\|video_console\|console' "$F/out/feeds/xnu-3199e8bc/osfmk/mach/"*.h 2>/dev/null | head -10
echo
echo "=== how vc_progress_white is gated (mach config) ==="
grep -rn 'vc_progress_white\|MACH_VC\|vc_progress' "$F/out/feeds/xnu-3199e8bc/osfmk/conf" 2>/dev/null | head -10
echo "DEFCONFIG_DISPLAY_DONE"
