#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/push/final2.log"
exec >"$LOG" 2>&1
echo "final at $(date -Iseconds)"
cd "$W"
echo "=== workspace: commit the remaining logs ==="
git add -A 2>/dev/null
git -c user.name="AodingGHS" -c user.email="aoding@users.noreply.github.com" commit -m "push: record repo check logs" 2>&1 | tail -2
timeout 120 git push origin main 2>&1 | tail -3
echo "workspace HEAD: $(git log --oneline -1)"
echo "workspace changes: $(git status --porcelain | wc -l)"
echo
echo "=== fork reachability (AodingGHS/UniXNU) ==="
timeout 30 git ls-remote --heads https://github.com/AodingGHS/UniXNU.git 2>&1 | head -5
echo "ls-remote rc=$?"
echo
echo "=== upstream clone state summary ==="
cd /home/sx/UniXNU
echo "HEAD: $(git log --oneline -1)"
echo "changes: $(git status --porcelain | wc -l)"
git status --porcelain | head -15
echo "FINAL2_DONE"
