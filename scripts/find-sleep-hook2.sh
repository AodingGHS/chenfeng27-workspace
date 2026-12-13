#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/find-sleep-hook2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
X="$HOME/UniXNU/out/chenfeng27/ipados-27.0.1-24A446/chenfeng27/tree/.cache/xnu-work"
echo "=== XNU tree present? ==="
ls -d "$X" 2>/dev/null || echo "missing"
echo
echo "=== definitions / declarations in XNU ==="
grep -rn 'arm64_platform_sleep_hook' "$X" 2>/dev/null | head -10
echo
echo "=== sheng repo ==="
grep -rn 'arm64_platform_sleep_hook' "$HOME/UniXNU-sheng" 2>/dev/null | head -10
echo
echo "=== other device repos ==="
for r in "$HOME/UniXNU-chenfeng" "$HOME/UniXNU-qemu" "$HOME/UniXNU-peridot"; do
  grep -rn 'arm64_platform_sleep_hook' "$r" 2>/dev/null | head -3
done
echo "FIND_SLEEP_HOOK2_DONE"
