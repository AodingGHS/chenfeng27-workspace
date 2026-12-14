#!/usr/bin/env bash
set -u
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
cd "$W"
echo "=== real untracked files (all, not collapsed) ==="
git status --porcelain --untracked-files=all 2>/dev/null | grep '^??' | sed 's/^?? //' > /tmp/untracked.txt
wc -l /tmp/untracked.txt
echo
echo "=== binary-ish untracked (magic / extension) ==="
while IFS= read -r f; do
  [ -f "$f" ] || continue
  magic=$(head -c 4 "$f" 2>/dev/null | od -An -tx1 | tr -d ' \n')
  case "$f" in
    *.efi|*.img|*.bin|*.so|*.a|*.o|*.zip|*.gz) echo "EXT  $f" ;;
    *) case "$magic" in
         7f454c46*) echo "ELF  $f" ;;
         4d5a*) echo "MZ   $f" ;;
         504b0304*) echo "ZIP  $f" ;;
         1f8b*) echo "GZ   $f" ;;
       esac ;;
  esac
done < /tmp/untracked.txt | head -40
echo
echo "=== top-level untracked entries ==="
cut -d/ -f1 /tmp/untracked.txt | sort | uniq -c | sort -rn | head -20
echo
echo "=== files > 500 KB among untracked ==="
while IFS= read -r f; do [ -f "$f" ] && { sz=$(stat -c%s "$f" 2>/dev/null || echo 0); [ "$sz" -gt 500000 ] && echo "$sz $f"; }; done < /tmp/untracked.txt | sort -rn | head -20
echo
echo "=== dist/ and stockbase content ==="
find dist -type f 2>/dev/null | head -10
find build-logs/stockbase -type f 2>/dev/null | head -10
echo
echo "=== tracked TASK files? ==="
git ls-files 'TASK*' 2>/dev/null
echo
echo "=== .gitignore binary rules already present? ==="
grep -n 'efi\|img\|bin\|extracted\|host_test' .gitignore 2>/dev/null | head -10
