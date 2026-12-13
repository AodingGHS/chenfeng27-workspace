#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pmgr-context.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
SOC="$HOME/UniXNU/out/feeds/UniXNU-sm8550-common-d37b04b3/patches"
echo "=== patches mentioning XNU_SHENG_PMGR ==="
grep -rln 'XNU_SHENG_PMGR' "$SOC" 2>/dev/null
echo
echo "=== patches mentioning sheng_pmgr_run ==="
grep -rln 'sheng_pmgr_run' "$SOC" 2>/dev/null
echo
for p in $(grep -rl 'sheng_pmgr_run' "$SOC" 2>/dev/null); do
  echo "--- $p"
  awk '/^diff --git a\/bsd\/kern\/bsd_init.c/{f=1} f' "$p" | head -30
  echo
done
echo "=== does the sm8550 series list them? ==="
grep -v '^#' "$SOC/xnu-12377/series" 2>/dev/null | head -20
echo "PMGR_CONTEXT_DONE"
