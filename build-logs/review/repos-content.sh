#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
O="$W/build-logs/review"
exec >"$O/repos-content.log" 2>&1
echo "repos content at $(date -Iseconds)"
for d in "$W"/device-repos/*/; do
  [ -d "$d/.git" ] || continue
  echo "=== $(basename "$d") ==="
  ( cd "$d" && git ls-files | head -30 && echo "  files: $(git ls-files | wc -l)" )
  echo
done
echo
echo "=== workspace top-level code layout ==="
cd "$W"
ls -d */ 2>/dev/null
echo
echo "=== scripts count / diagnostics ==="
ls scripts 2>/dev/null | wc -l
ls diagnostics 2>/dev/null
echo
echo "=== the TASK files (specs) ==="
ls TASK-*.md 2>/dev/null
echo "REPOS_CONTENT_DONE"
