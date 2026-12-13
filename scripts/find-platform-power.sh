#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/find-platform-power.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== device repos that ship a platform power script ==="
for r in "$HOME/UniXNU-chenfeng" "$HOME/UniXNU-sheng" "$HOME/UniXNU-peridot" "$HOME/UniXNU-qemu"; do
  echo "-- $r"
  ls "$r/scripts" 2>/dev/null | grep -i -E 'platform|power' | head -5
done
echo
echo "=== what the sheng script defines ==="
f="$HOME/UniXNU-sheng/scripts/build-sheng-platform-power.py"
[ -f "$f" ] && grep -n 'sleep_hook\|def main\|cc(\|clang' "$f" | head -12
echo
echo "=== is build-platform-power.py in the assembled trees? ==="
find "$HOME/UniXNU/out" -maxdepth 6 -name 'build-platform-power.py' 2>/dev/null | head -3
echo "FIND_PLATFORM_POWER_DONE"
