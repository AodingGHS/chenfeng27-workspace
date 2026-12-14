#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/display-fb.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== framebuffer base + geometry references (0xE3940000 / 1236 / 2750) ==="
grep -rn -i '0xE3940000\|1236\|2750\|depth.*32\|splash_region\|Display_Reserved' \
  "$W/ios27" "$W/chenfeng-mu" "$W/build-logs/sm8635" 2>/dev/null | grep -iE 'fb|frame|display|splash|1236|2750|E394' | head -20
echo
echo "=== check_memory.py framebuffer() ==="
grep -n -B 2 -A 20 'def framebuffer' "$W/ios27/check_memory.py" 2>/dev/null
echo
echo "=== BootArgs.h video section ==="
grep -n -A 25 -i 'video\|frame' "$W/chenfeng-handoff/DarwinBootPkg/Driver/BootArgs.h" 2>/dev/null | head -50
echo "DISPLAY_FB_DONE"
