#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/push/final3.log"
exec >"$LOG" 2>&1
echo "final3 at $(date -Iseconds)"
cd "$W"
git add -A 2>/dev/null
git -c user.name="AodingGHS" -c user.email="aoding@users.noreply.github.com" commit -m "push: record fork inspection" 2>&1 | tail -2
timeout 120 git push origin main 2>&1 | tail -3
echo "HEAD: $(git log --oneline -1)"
echo "changes: $(git status --porcelain | wc -l)"
echo "=== remote head ==="
timeout 30 git ls-remote --heads origin main 2>/dev/null
echo "FINAL3_DONE"
