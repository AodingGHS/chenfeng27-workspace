#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
echo "=== workspace git repos (top level) ==="
git rev-parse --show-toplevel 2>&1
echo
echo "=== remotes ==="
git remote -v 2>&1
echo
echo "=== branch / status summary ==="
git branch --show-current 2>&1
git status --short 2>&1 | head -40
echo
echo "=== counts ==="
echo "modified: $(git status --porcelain 2>/dev/null | grep -c '^ M\|^M ')"
echo "untracked: $(git status --porcelain 2>/dev/null | grep -c '^??')"
echo
echo "=== last commits ==="
git log --oneline -5 2>&1
echo
echo "=== subdirectories that are their own git repos ==="
find "$W" -maxdepth 3 -name .git -not -path "*/node_modules/*" 2>/dev/null | head -20
echo
echo "=== .gitignore top ==="
head -40 .gitignore 2>/dev/null
echo
echo "=== dirs at top ==="
ls -d */ 2>/dev/null
