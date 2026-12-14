#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/image-behavior.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== chenfeng-handoff/build.log (staged changes) ==="
cat "$W/build-logs/chenfeng-handoff/build.log" 2>/dev/null
echo
echo "=== chenfeng-handoff/fastboot logs (device test outcome) ==="
cat "$W/build-logs/chenfeng-handoff/fastboot-20261213-083826.log" 2>/dev/null
echo "---"
cat "$W/build-logs/chenfeng-handoff/fastboot-retest-20261213-084321.log" 2>/dev/null
echo
echo "=== chenfeng-handoff/kernel-1.log (kernel behavior) ==="
cat "$W/build-logs/chenfeng-handoff/kernel-1.log" 2>/dev/null
echo
echo "=== chenfeng-ios27-cpu fastboot log ==="
cat "$W/build-logs/chenfeng-ios27-cpu/fastboot-20261213-085322.log" 2>/dev/null
echo
echo "=== AI-HANDOFF.md: handoff / ios27-cpu image mentions ==="
grep -n -i 'Mu-chenfeng-handoff\|ios27-cpu\|handoff.img' "$W/AI-HANDOFF.md" 2>/dev/null | head -10
echo "IMAGE_BEHAVIOR_DONE"
