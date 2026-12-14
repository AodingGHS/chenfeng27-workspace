#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/platform-console.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== armvirt-platform-personality.patch (current chenfeng platform) ==="
cat "$F/patches/xnu-12377/armvirt-platform-personality.patch" 2>/dev/null | head -80
echo
echo "=== bcm2837-machine-config.patch (reference: console/framebuffer setup) ==="
grep -n -i 'video\|console\|framebuffer\|gop\|vc_\|pe_initialize\|display' "$F/patches/xnu-12377/bcm2837-machine-config.patch" 2>/dev/null | head -30
echo
echo "=== PE_initialize_console call sites in the XNU tree ==="
grep -rn 'PE_initialize_console' "$F/out/feeds/xnu-3199e8bc/osfmk" 2>/dev/null | head -10
echo
echo "=== video_console initialization: pe_initialize_console / vc_init ==="
grep -n 'PE_initialize_console\|vc_progress_initialize\|vc_init\|console_init\|PE_create_console' \
  "$F/out/feeds/xnu-3199e8bc/osfmk/console/video_console.c" 2>/dev/null | head -10
echo "PLATFORM_CONSOLE_DONE"
