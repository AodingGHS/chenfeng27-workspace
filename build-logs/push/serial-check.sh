#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
echo "=== tracked files already containing the device serial ==="
git grep -l '<device-serial>' -- . 2>/dev/null | head -20
echo "--- tracked count ---"
git grep -l '<device-serial>' -- . 2>/dev/null | wc -l
echo
echo "=== history occurrences (commits) ==="
git log --all --oneline -S'<device-serial>' 2>/dev/null | head -10
echo
echo "=== remote visibility check (git ls-remote) ==="
timeout 20 git ls-remote --heads origin 2>&1 | head -5
