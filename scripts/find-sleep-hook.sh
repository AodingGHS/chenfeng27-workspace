#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/find-sleep-hook.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== in the local UniXNU checkout ==="
grep -rn 'arm64_platform_sleep_hook' "$HOME/UniXNU" 2>/dev/null | head -10
echo
echo "=== in the sm8550 feed ==="
grep -rn 'arm64_platform_sleep_hook' "$HOME/UniXNU/out/feeds/UniXNU-sm8550-common-d37b04b3" 2>/dev/null | head -10
echo
echo "=== who references it (ArmCpu source) ==="
grep -rn 'platform_sleep' "$HOME/UniXNU/out/feeds/UniXNU-sm8550-common-d37b04b3" 2>/dev/null | head -10
echo
echo "=== components that mention platform power ==="
grep -rn 'platform-power\|PlatformPower\|platform_power' "$HOME/UniXNU/components.toml" "$HOME/UniXNU-sheng/board.toml" 2>/dev/null | head -10
echo "FIND_SLEEP_HOOK_DONE"
