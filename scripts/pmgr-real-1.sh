#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/pmgr-real-1.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== chenfeng IPSW cache =="
ls -l "$HOME/UniXNU/out/ipsw/20H392/" 2>/dev/null | head -10
echo
echo "== platform-power script's original kernelcache path =="
grep -n "original = ROOT\|ORIGINAL_KERNELCACHE_SHA256\|kernelcache.release" "$HOME/UniXNU-chenfeng/scripts/build-platform-power.py" | head -10
echo
echo "== audit tool usage =="
python3 "$HOME/UniXNU/out/chenfeng/tree/scripts/audit-amfi-pmgr-contract.py" --help 2>&1 | head -20
echo "PMGR_REAL_1_DONE"
