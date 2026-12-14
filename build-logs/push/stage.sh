#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
git add -A 2>&1
echo "=== staged summary ==="
git diff --cached --stat 2>/dev/null | tail -5
echo
echo "=== staged file count by type ==="
git diff --cached --name-only 2>/dev/null | sed 's/.*\.//' | sort | uniq -c | sort -rn | head -12
echo
echo "=== any staged binary-ish? ==="
git diff --cached --name-only 2>/dev/null | while read -r f; do
  case "$f" in
    *.efi|*.img|*.bin|*.so|*.a|*.o|*.zip|*.gz|*.tar) echo "BIN $f" ;;
  esac
  [ -f "$f" ] && { m=$(head -c4 "$f" 2>/dev/null | od -An -tx1 | tr -d ' \n'); case "$m" in 7f454c46*) echo "ELF $f";; 4d5a*) echo "MZ $f";; esac; }
done | head -10
echo
echo "=== staged largest files ==="
git diff --cached --name-only 2>/dev/null | while read -r f; do [ -f "$f" ] && echo "$(stat -c%s "$f") $f"; done | sort -rn | head -8
echo
echo "=== serial still present in staged content? ==="
git diff --cached -U0 2>/dev/null | grep -c '<device-serial>' || true
echo
echo "=== staged top-level ==="
git diff --cached --name-only 2>/dev/null | cut -d/ -f1 | sort | uniq -c | sort -rn | head -12
