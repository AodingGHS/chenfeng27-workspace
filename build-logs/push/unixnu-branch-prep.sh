#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/push/unixnu-branch-prep.log"
exec >"$LOG" 2>&1
echo "prep at $(date -Iseconds)"
cd /home/sx/UniXNU
echo "=== superproject HEAD / branch ==="
git log --oneline -1
git branch --show-current
echo
echo "=== DarwinBoot submodule state ==="
git submodule status drivers/DarwinBoot 2>/dev/null
if [ -d drivers/DarwinBoot/.git ] || [ -f drivers/DarwinBoot/.git ]; then
  ( cd drivers/DarwinBoot && echo "  sub HEAD: $(git log --oneline -1 2>/dev/null)" && echo "  sub remote: $(git remote -v 2>/dev/null | head -1)" && echo "  sub changes: $(git status --porcelain 2>/dev/null | wc -l)" && git status --porcelain 2>/dev/null | head -10 )
fi
echo
echo "=== superproject diff (submodule pointer) ==="
git diff drivers/DarwinBoot 2>/dev/null | head -10
echo
echo "=== what the commit would contain ==="
git add -A 2>/dev/null
git status --short 2>/dev/null | head -20
echo
echo "=== diffstat of staged ==="
git diff --cached --stat 2>/dev/null | tail -8
echo "PREP_DONE"
