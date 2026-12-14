#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
LOG="$W/build-logs/push/repos-final.log"
exec >"$LOG" 2>&1
echo "repos final check at $(date -Iseconds)"
echo
echo "=== 1) workspace: commit the remaining push helpers ==="
git add -A 2>/dev/null
git -c user.name="AodingGHS" -c user.email="aoding@users.noreply.github.com" commit -m "push: record the push helper and log" 2>&1 | tail -2
timeout 120 git push origin main 2>&1 | tail -3
echo "workspace HEAD: $(git log --oneline -1)"
echo "workspace changes: $(git status --porcelain | wc -l)"
echo
echo "=== 2) device repos: unpushed commits? ==="
for d in "$W"/device-repos/*/; do
  [ -d "$d/.git" ] || continue
  name=$(basename "$d")
  echo "--- $name"
  ( cd "$d"
    git fetch origin 2>/dev/null
    ahead=$(git rev-list --count origin/main..HEAD 2>/dev/null)
    behind=$(git rev-list --count HEAD..origin/main 2>/dev/null)
    echo "  head: $(git log --oneline -1)"
    echo "  ahead=$ahead behind=$behind"
    if [ "${ahead:-0}" -gt 0 ]; then
      timeout 120 git push origin main 2>&1 | tail -2
      echo "  pushed"
    else
      echo "  nothing to push"
    fi
  )
done
echo
echo "=== 3) ~/UniXNU (upstream clone) - read only ==="
if [ -d /home/sx/UniXNU/.git ]; then
  ( cd /home/sx/UniXNU && echo "head: $(git log --oneline -1)" && echo "changes: $(git status --porcelain | wc -l)" && git remote -v | head -2 )
else
  echo "no ~/UniXNU checkout"
fi
echo "REPOS_FINAL_DONE"
