#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/xnu-display-src.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== does the patched XNU tree reference the display drivers? =="
grep -rln "NativeLegacyDisplay\|NativeMobileDisplay\|GopFramebuffer" "$X" 2>/dev/null | head -10
echo
echo "== iokit conf files mentioning display driver =="
grep -rn "NativeLegacyDisplay\|NativeMobileDisplay\|GopFramebuffer" "$X/iokit/conf" 2>/dev/null | head -10
echo
echo "== the switches the build script reads =="
grep -n "NATIVE_MOBILE_DISPLAY\|NATIVE_LEGACY_DISPLAY" "$HOME/UniXNU/out/chenfeng/tree/scripts/build-xnu-4k-baseline.sh" | head -12
echo "XNU_DISPLAY_SRC_DONE"
