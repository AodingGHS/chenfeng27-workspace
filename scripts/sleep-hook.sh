#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/sleep-hook.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree"
echo "== who defines arm64_platform_sleep_hook =="
grep -rn "arm64_platform_sleep_hook" "$T/drivers" "$T/package" 2>/dev/null | head -10
echo
echo "== archives built =="
ls -l "$T/build"/*/lib*.a 2>/dev/null | head -10
echo
echo "== symbol in each archive =="
for a in $(ls "$T/build"/*/lib*.a 2>/dev/null); do
  printf '%-60s ' "$(basename $(dirname "$a"))/$(basename "$a")"
  if nm -g --defined-only "$a" 2>/dev/null | grep -q "arm64_platform_sleep_hook"; then echo DEFINES; else echo "-"; fi
done
echo
echo "== ArmCpu INF/personality guard =="
grep -rn "platform_sleep_hook\|XNU_ARMCPU\|ARM_DT_PLATFORM" "$T/drivers/ArmCpu"/*.cpp "$T/drivers/ArmCpu"/*.h 2>/dev/null | head -10
echo "SLEEP_HOOK_DONE"
