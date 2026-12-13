#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-pmgr-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
for f in /tmp/kcrumb2-k1.log /tmp/kcrumb2-k2.log; do
  echo "======== $f ($(wc -l < "$f") lines) ========"
  grep -n -i "pmgr\|bridge\|audit\|PASS:\|stub" "$f" | head -15
done
echo
echo "=== libShengPlatformPower.a now ==="
ls -l "$HOME/UniXNU/out/chenfeng/tree/build/sheng-platform-power/" 2>/dev/null
echo
echo "=== build-report.json mode/source ==="
cat "$HOME/UniXNU/out/chenfeng/tree/build/sheng-platform-power/build-report.json" 2>/dev/null | head -20
echo "CRUMB_PMGR_CHECK_DONE"
