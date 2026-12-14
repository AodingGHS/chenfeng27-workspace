#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/push/unixnu-check.log"
exec >"$LOG" 2>&1
echo "~/UniXNU check at $(date -Iseconds)"
cd /home/sx/UniXNU 2>/dev/null || { echo "no ~/UniXNU"; exit 0; }
echo "=== remotes ==="
git remote -v
echo
echo "=== branches ==="
git branch -a 2>/dev/null | head -10
echo "current: $(git branch --show-current)"
echo
echo "=== local changes ==="
git status --short | head -20
echo
echo "=== diff stat ==="
git diff --stat | tail -5
echo
echo "=== unpushed commits vs origin ==="
git rev-list --count origin/main..HEAD 2>/dev/null
echo
echo "=== is there a fork remote (AodingGHS)? ==="
git remote -v | grep -i aoding || echo "no AodingGHS remote configured"
echo "UNIXNU_CHECK_DONE"
