#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
echo "=== files in the working tree (non-ignored) containing the serial ==="
git grep -l '<device-serial>' 2>/dev/null | head -10
echo
echo "=== staged blobs containing the serial ==="
git diff --cached --name-only 2>/dev/null | while read -r f; do
  [ -f "$f" ] || continue
  grep -l '<device-serial>' "$f" 2>/dev/null
done | head -10
echo
echo "=== which staged diff hunk has it ==="
git diff --cached -U1 2>/dev/null | grep -n -B3 -A3 '<device-serial>' | head -20
